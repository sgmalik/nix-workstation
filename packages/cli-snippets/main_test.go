package main

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestParseZshReader(t *testing.T) {
	entries := parseZshReader(strings.NewReader(": 1700000000:0;git status\n: 1700000060:1;git commit \\\n-m 'fix bug'\nplain command\n\n"))
	if len(entries) != 3 {
		t.Fatalf("expected 3 entries, got %d", len(entries))
	}
	if got := entries[0].Timestamp; !got.Equal(time.Unix(1700000000, 0)) {
		t.Errorf("timestamp = %v", got)
	}
	if got := entries[1].Command; got != "git commit \n-m 'fix bug'" {
		t.Errorf("continuation = %q", got)
	}
	if entries[2].Command != "plain command" {
		t.Errorf("plain command = %q", entries[2].Command)
	}
}

func TestParseBashReader(t *testing.T) {
	entries := parseBashReader(strings.NewReader("#1700000000\ngit status\nplain command\n#not-a-timestamp\n"))
	if len(entries) != 3 {
		t.Fatalf("expected 3 entries, got %d", len(entries))
	}
	if !entries[0].Timestamp.Equal(time.Unix(1700000000, 0)) || entries[1].Timestamp.IsZero() == false {
		t.Errorf("unexpected timestamps: %#v", entries)
	}
	if entries[2].Command != "#not-a-timestamp" {
		t.Errorf("comment = %q", entries[2].Command)
	}
}

func TestAppendAndLoadEntries(t *testing.T) {
	home := t.TempDir()
	if err := appendRecord(home, []string{"--cmd", "make test", "--cwd", "/work/project"}); err != nil {
		t.Fatal(err)
	}
	entries, tags := loadEntriesFromHistory(home, strings.NewReader("make test\nls\n"), "zsh")
	if len(entries) != 1 || entries[0].Command != "make test" {
		t.Fatalf("entries = %#v", entries)
	}
	if entries[0].CWD != "/work/project" || entries[0].Timestamp.IsZero() || len(tags) != 0 {
		t.Fatalf("entry = %#v, tags = %#v", entries[0], tags)
	}
}

func TestNormalizeNoiseAndTags(t *testing.T) {
	if got := normalizeCmd("one \\\n  two\n three"); got != "one two three" {
		t.Errorf("normalizeCmd = %q", got)
	}
	for _, cmd := range []string{"x", "界", "z project", "ls", "clear"} {
		if !isNoise(cmd) {
			t.Errorf("%q should be noise", cmd)
		}
	}
	home := t.TempDir()
	if err := toggleTag(home, "git status"); err != nil {
		t.Fatal(err)
	}
	if !loadTagged(home)["git status"] {
		t.Fatal("tag was not persisted")
	}
	if err := toggleTag(home, "git status"); err != nil {
		t.Fatal(err)
	}
	if loadTagged(home)["git status"] {
		t.Fatal("tag was not removed")
	}
}

func TestInstallIsIdempotent(t *testing.T) {
	home := t.TempDir()
	rcPath := filepath.Join(home, ".zshrc")
	if err := os.WriteFile(rcPath, []byte("export PATH=/bin\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := installHook(home, "/tmp/cli snippets"); err != nil {
		t.Fatal(err)
	}
	if err := installHook(home, "/new/path/cli-snippets"); err != nil {
		t.Fatal(err)
	}
	content, err := os.ReadFile(rcPath)
	if err != nil {
		t.Fatal(err)
	}
	if strings.Count(string(content), hookBeginMarker) != 1 || !strings.Contains(string(content), "/new/path/cli-snippets") {
		t.Fatalf("unexpected .zshrc:\n%s", content)
	}
}
