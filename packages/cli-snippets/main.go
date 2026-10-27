package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"

	"github.com/atotto/clipboard"
	"github.com/charmbracelet/bubbles/textinput"
	tea "github.com/charmbracelet/bubbletea"
)

const (
	enrichedLogName = ".cli-snippets-enriched.jsonl"
	tagsFileName    = ".cli-snippets-tags.json"
	hookBeginMarker = "# cli-snippets-hook-begin"
	hookEndMarker   = "# cli-snippets-hook-end"
	maxEntries      = 500
)

type richRecord struct {
	Cmd  string `json:"cmd"`
	CWD  string `json:"cwd"`
	Ts   int64  `json:"ts"`
	Exit int    `json:"exit"`
}

type entry struct {
	Command   string
	CWD       string
	Timestamp time.Time
	Tagged    bool
}

var zshExtRe = regexp.MustCompile(`^: (\d+):\d+;(.*)$`)

func main() {
	home, err := os.UserHomeDir()
	if err != nil {
		fmt.Fprintln(os.Stderr, "cli-snippets: cannot determine home directory")
		os.Exit(1)
	}

	args := os.Args[1:]
	if len(args) == 0 {
		runTUI(home)
		return
	}
	switch args[0] {
	case "append":
		_ = appendRecord(home, args[1:]) // Shell hooks must remain silent.
	case "fzf-list":
		runFzfList(home)
	case "list":
		runList(home)
	case "tag":
		if len(args) < 2 {
			fatal("usage: cli-snippets tag <command>")
		}
		if err := toggleTag(home, strings.Join(args[1:], " ")); err != nil {
			fatal("tag: " + err.Error())
		}
	case "install":
		if err := installHook(home, selfPath()); err != nil {
			fatal("install: " + err.Error())
		}
		fmt.Printf("cli-snippets hook installed in %s\nsource %s or open a new terminal.\n", filepath.Join(home, ".zshrc"), filepath.Join(home, ".zshrc"))
	case "help", "--help", "-h":
		printUsage()
	default:
		fatal("unknown command: " + args[0])
	}
}

func fatal(message string) {
	fmt.Fprintln(os.Stderr, "cli-snippets:", message)
	os.Exit(1)
}

func printUsage() {
	fmt.Println(`Usage: cli-snippets [command]

Commands:
  append --cmd <command> --cwd <directory>  Record a command (used by shell hook)
  fzf-list                                  Emit commands for fzf
  list                                      Print searchable command history
  tag <command>                             Toggle a command's starred status
  install                                   Install or update the zsh hook

With no command, opens the interactive command browser.`)
}

func appendRecord(home string, args []string) error {
	var cmd, cwd string
	for i := 0; i+1 < len(args); i++ {
		switch args[i] {
		case "--cmd":
			cmd, i = args[i+1], i+1
		case "--cwd":
			cwd, i = args[i+1], i+1
		}
	}
	if strings.TrimSpace(cmd) == "" {
		return nil
	}
	file, err := os.OpenFile(filepath.Join(home, enrichedLogName), os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0o644)
	if err != nil {
		return err
	}
	defer func() { _ = file.Close() }()
	record, err := json.Marshal(richRecord{Cmd: cmd, CWD: cwd, Ts: time.Now().Unix()})
	if err != nil {
		return err
	}
	_, err = fmt.Fprintln(file, string(record))
	return err
}

func parseZshReader(r io.Reader) []entry {
	scanner := newScanner(r)
	var entries []entry
	for scanner.Scan() {
		line := scanner.Text()
		if match := zshExtRe.FindStringSubmatch(line); match != nil {
			ts, _ := strconv.ParseInt(match[1], 10, 64)
			cmd := match[2]
			for strings.HasSuffix(cmd, `\`) && scanner.Scan() {
				cmd = strings.TrimSuffix(cmd, `\`) + "\n" + scanner.Text()
			}
			if cmd = strings.TrimSpace(cmd); cmd != "" {
				entries = append(entries, entry{Command: cmd, Timestamp: time.Unix(ts, 0)})
			}
			continue
		}
		if line = strings.TrimSpace(line); line != "" {
			entries = append(entries, entry{Command: line})
		}
	}
	return entries
}

func parseBashReader(r io.Reader) []entry {
	scanner := newScanner(r)
	var entries []entry
	var timestamp time.Time
	for scanner.Scan() {
		line := scanner.Text()
		if strings.HasPrefix(line, "#") {
			if ts, err := strconv.ParseInt(line[1:], 10, 64); err == nil {
				timestamp = time.Unix(ts, 0)
				continue
			}
		}
		if line = strings.TrimSpace(line); line != "" {
			entries = append(entries, entry{Command: line, Timestamp: timestamp})
			timestamp = time.Time{}
		}
	}
	return entries
}

func newScanner(r io.Reader) *bufio.Scanner {
	scanner := bufio.NewScanner(r)
	scanner.Buffer(make([]byte, 64*1024), 1024*1024)
	return scanner
}

func parseHistory(path, shell string) []entry {
	file, err := os.Open(path)
	if err != nil {
		return nil
	}
	defer func() { _ = file.Close() }()
	if shell == "bash" {
		return parseBashReader(file)
	}
	return parseZshReader(file)
}

func detectShell(home string) string {
	if strings.Contains(os.Getenv("SHELL"), "zsh") {
		return "zsh"
	}
	if _, err := os.Stat(filepath.Join(home, ".zsh_history")); err == nil {
		return "zsh"
	}
	return "bash"
}

func historyPath(home, shell string) string {
	if shell == "bash" {
		return filepath.Join(home, ".bash_history")
	}
	return filepath.Join(home, ".zsh_history")
}

func loadEnrichedIndex(home string) map[string]richRecord {
	file, err := os.Open(filepath.Join(home, enrichedLogName))
	if err != nil {
		return map[string]richRecord{}
	}
	defer func() { _ = file.Close() }()
	index := make(map[string]richRecord)
	for scanner := newScanner(file); scanner.Scan(); {
		var record richRecord
		if json.Unmarshal(scanner.Bytes(), &record) == nil && strings.TrimSpace(record.Cmd) != "" {
			index[record.Cmd] = record
		}
	}
	return index
}

func loadEntries(home string) ([]entry, map[string]bool) {
	return loadEntriesFromHistory(home, nil, detectShell(home))
}

func loadEntriesFromHistory(home string, history io.Reader, shell string) ([]entry, map[string]bool) {
	var raw []entry
	if history != nil {
		if shell == "bash" {
			raw = parseBashReader(history)
		} else {
			raw = parseZshReader(history)
		}
	} else {
		raw = parseHistory(historyPath(home, shell), shell)
	}
	index := loadEnrichedIndex(home)
	tagged := loadTagged(home)
	seen := make(map[string]bool)
	for i := range raw {
		if record, ok := index[raw[i].Command]; ok {
			raw[i].CWD = record.CWD
			if raw[i].Timestamp.IsZero() {
				raw[i].Timestamp = time.Unix(record.Ts, 0)
			}
		}
		raw[i].Tagged = tagged[raw[i].Command]
		seen[raw[i].Command] = true
	}
	for command, record := range index {
		if !seen[command] {
			raw = append(raw, entry{Command: command, CWD: record.CWD, Timestamp: time.Unix(record.Ts, 0), Tagged: tagged[command]})
		}
	}
	sort.SliceStable(raw, func(i, j int) bool { return raw[i].Timestamp.After(raw[j].Timestamp) })
	filtered := raw[:0]
	for _, item := range raw {
		if !isNoise(item.Command) {
			filtered = append(filtered, item)
		}
	}
	return filtered, tagged
}

func isNoise(cmd string) bool {
	cmd = strings.TrimSpace(cmd)
	if len([]rune(cmd)) <= 1 || cmd == "z" || strings.HasPrefix(cmd, "z ") {
		return true
	}
	switch cmd {
	case "ls", "ll", "la", "pwd", "cd", "clear", "history", "exit":
		return true
	}
	return false
}

func loadTagged(home string) map[string]bool {
	data, err := os.ReadFile(filepath.Join(home, tagsFileName))
	if err != nil {
		return make(map[string]bool)
	}
	tags := make(map[string]bool)
	if json.Unmarshal(data, &tags) != nil {
		return make(map[string]bool)
	}
	return tags
}

func toggleTag(home, command string) error {
	command = strings.TrimSpace(command)
	if command == "" {
		return fmt.Errorf("command cannot be blank")
	}
	tags := loadTagged(home)
	if tags[command] {
		delete(tags, command)
	} else {
		tags[command] = true
	}
	data, err := json.MarshalIndent(tags, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(filepath.Join(home, tagsFileName), data, 0o644)
}

func normalizeCmd(cmd string) string {
	cmd = strings.ReplaceAll(cmd, "\\\n", " ")
	cmd = strings.ReplaceAll(cmd, "\n", " ")
	return strings.Join(strings.Fields(cmd), " ")
}

func shortPath(path, home string) string {
	if path == "" {
		return ""
	}
	if path == home {
		return "~"
	}
	if strings.HasPrefix(path, home+string(os.PathSeparator)) {
		return "~" + strings.TrimPrefix(path, home)
	}
	return path
}

func relTime(t time.Time) string {
	if t.IsZero() {
		return ""
	}
	d := time.Since(t)
	switch {
	case d < time.Minute:
		return "now"
	case d < time.Hour:
		return fmt.Sprintf("%dm", int(d.Minutes()))
	case d < 24*time.Hour:
		return fmt.Sprintf("%dh", int(d.Hours()))
	default:
		return fmt.Sprintf("%dd", int(d.Hours()/24))
	}
}

func entryLabel(item entry, home string) string {
	prefix := "  "
	if item.Tagged {
		prefix = "★ "
	}
	label := prefix + normalizeCmd(item.Command)
	if cwd := shortPath(item.CWD, home); cwd != "" {
		label += "   " + cwd
	}
	if relative := relTime(item.Timestamp); relative != "" {
		label += "   " + relative
	}
	return label
}

func runFzfList(home string) {
	entries, _ := loadEntries(home)
	seen := make(map[string]bool)
	count := 0
	for _, item := range entries {
		command := normalizeCmd(item.Command)
		if command == "" || seen[command] {
			continue
		}
		seen[command] = true
		fmt.Printf("%s\t%s\n", entryLabel(item, home), command)
		count++
		if count == maxEntries {
			return
		}
	}
}

func runList(home string) {
	entries, _ := loadEntries(home)
	for _, item := range entries {
		fmt.Println(entryLabel(item, home))
	}
}

func selfPath() string {
	path, err := os.Executable()
	if err != nil {
		return "cli-snippets"
	}
	if path, err = filepath.Abs(path); err == nil {
		return path
	}
	return "cli-snippets"
}

func shellQuote(value string) string { return "'" + strings.ReplaceAll(value, "'", "'\\''") + "'" }

func zshHookBlock(binary string) string {
	quoted := shellQuote(binary)
	return fmt.Sprintf(`%s
_cli_snippets_enrich() {
  local _cmd
  _cmd=$(fc -ln -1 2>/dev/null)
  _cmd="${_cmd#"${_cmd%%%%[![:space:]]*}"}"
  [ -z "$_cmd" ] && return 0
  %s append --cmd "$_cmd" --cwd "$PWD" >/dev/null 2>&1
}
precmd_functions+=(_cli_snippets_enrich)

_cs_pick() {
  local result
  result=$(%s fzf-list | fzf --delimiter $'\t' --with-nth 1 --height 50%% --layout reverse --border rounded)
  [[ -z "$result" ]] && { zle redisplay; return; }
  BUFFER="${result##*$'\t'}"
  CURSOR=${#BUFFER}
  zle redisplay
}
zle -N _cs_pick
bindkey '\es' _cs_pick
%s`, hookBeginMarker, quoted, quoted, hookEndMarker)
}

func installHook(home, binary string) error {
	rcPath := filepath.Join(home, ".zshrc")
	data, err := os.ReadFile(rcPath)
	if err != nil && !os.IsNotExist(err) {
		return err
	}
	content := string(data)
	block := zshHookBlock(binary)
	if start := strings.Index(content, hookBeginMarker); start >= 0 {
		endMarker := strings.Index(content[start:], hookEndMarker)
		if endMarker < 0 {
			return fmt.Errorf("found %s without %s in %s", hookBeginMarker, hookEndMarker, rcPath)
		}
		end := start + endMarker + len(hookEndMarker)
		content = content[:start] + block + content[end:]
	} else {
		content = strings.TrimRight(content, "\n") + "\n\n" + block + "\n"
	}
	return os.WriteFile(rcPath, []byte(content), 0o644)
}

type clearAlertMsg struct{ sequence int }

type model struct {
	all         []entry
	filtered    []int
	cursor      int
	taggedOnly  bool
	searching   bool
	searchInput textinput.Model
	home        string
	tagged      map[string]bool
	alert       string
	alertSeq    int
	runCommand  string
	width       int
	height      int
}

func newModel(home string) model {
	entries, tags := loadEntries(home)
	input := textinput.New()
	input.Prompt = "search › "
	input.Placeholder = "filter commands"
	m := model{all: entries, home: home, tagged: tags, searchInput: input}
	m.applyFilter()
	return m
}

func (m model) Init() tea.Cmd { return nil }

func (m *model) applyFilter() {
	term := strings.ToLower(m.searchInput.Value())
	m.filtered = m.filtered[:0]
	for i, item := range m.all {
		if m.taggedOnly && !item.Tagged {
			continue
		}
		if term == "" || strings.Contains(strings.ToLower(item.Command), term) || strings.Contains(strings.ToLower(item.CWD), term) {
			m.filtered = append(m.filtered, i)
		}
	}
	if m.cursor >= len(m.filtered) {
		m.cursor = max(0, len(m.filtered)-1)
	}
}

func (m model) selected() *entry {
	if len(m.filtered) == 0 || m.cursor >= len(m.filtered) {
		return nil
	}
	return &m.all[m.filtered[m.cursor]]
}

func (m model) Update(message tea.Msg) (tea.Model, tea.Cmd) {
	switch message := message.(type) {
	case tea.WindowSizeMsg:
		m.width, m.height = message.Width, message.Height
	case clearAlertMsg:
		if message.sequence == m.alertSeq {
			m.alert = ""
		}
	case tea.KeyMsg:
		if m.searching {
			switch message.String() {
			case "esc":
				m.searching = false
				m.searchInput.Blur()
				m.applyFilter()
				return m, nil
			case "enter":
				m.searching = false
				m.searchInput.Blur()
				return m, nil
			}
			var cmd tea.Cmd
			m.searchInput, cmd = m.searchInput.Update(message)
			m.applyFilter()
			return m, cmd
		}
		switch message.String() {
		case "q", "ctrl+c":
			return m, tea.Quit
		case "j", "down":
			if m.cursor < len(m.filtered)-1 {
				m.cursor++
			}
		case "k", "up":
			if m.cursor > 0 {
				m.cursor--
			}
		case "/":
			m.searching = true
			return m, m.searchInput.Focus()
		case "t":
			if selected := m.selected(); selected != nil {
				if err := toggleTag(m.home, selected.Command); err != nil {
					m.alert = err.Error()
					return m, nil
				}
				selected.Tagged = !selected.Tagged
				m.tagged[selected.Command] = selected.Tagged
				m.alert = map[bool]string{true: "tagged", false: "untagged"}[selected.Tagged]
			}
		case "T":
			m.taggedOnly = !m.taggedOnly
			m.applyFilter()
		case "y", "enter":
			if selected := m.selected(); selected != nil {
				if err := clipboard.WriteAll(selected.Command); err != nil {
					m.alert = "clipboard unavailable"
				} else {
					m.alert = "copied"
				}
				m.alertSeq++
				sequence := m.alertSeq
				return m, tea.Tick(2*time.Second, func(time.Time) tea.Msg { return clearAlertMsg{sequence} })
			}
		case "x":
			if selected := m.selected(); selected != nil {
				m.runCommand = selected.Command
				return m, tea.Quit
			}
		}
	}
	return m, nil
}

func (m model) View() string {
	if m.width == 0 || m.height == 0 {
		return ""
	}
	header := fmt.Sprintf("cli-snippets  %d commands%s", len(m.filtered), map[bool]string{true: "  [tagged]", false: ""}[m.taggedOnly])
	if m.searching {
		header += "  " + m.searchInput.View()
	}
	lines := []string{header, strings.Repeat("─", max(1, m.width))}
	available := max(1, m.height-6)
	start := max(0, min(m.cursor-available/2, max(0, len(m.filtered)-available)))
	end := min(len(m.filtered), start+available)
	for i := start; i < end; i++ {
		prefix := "  "
		if i == m.cursor {
			prefix = "› "
		}
		label := prefix + entryLabel(m.all[m.filtered[i]], m.home)
		lines = append(lines, truncate(label, m.width))
	}
	for len(lines) < available+2 {
		lines = append(lines, "")
	}
	detail := ""
	if selected := m.selected(); selected != nil {
		detail = truncate(selected.Command, m.width)
	}
	lines = append(lines, strings.Repeat("─", max(1, m.width)), detail)
	status := "j/k move  / search  t tag  T tagged  y copy  x run  q quit"
	if m.alert != "" {
		status = m.alert
	}
	lines = append(lines, truncate(status, m.width))
	return strings.Join(lines, "\n")
}

func truncate(value string, width int) string {
	if width <= 0 || len([]rune(value)) <= width {
		return value
	}
	return string([]rune(value)[:max(0, width-1)]) + "…"
}

func runTUI(home string) {
	program := tea.NewProgram(newModel(home), tea.WithAltScreen())
	final, err := program.Run()
	if err != nil {
		fatal("TUI: " + err.Error())
	}
	if result, ok := final.(model); ok && result.runCommand != "" {
		command := exec.Command("/bin/zsh", "-lc", result.runCommand)
		command.Stdin, command.Stdout, command.Stderr = os.Stdin, os.Stdout, os.Stderr
		if err := command.Run(); err != nil {
			fmt.Fprintln(os.Stderr, "cli-snippets:", err)
		}
	}
}
