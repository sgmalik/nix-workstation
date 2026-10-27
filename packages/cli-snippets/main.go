package main

import (
	"bufio"
	"fmt"
	"io"
	"os"
	"time"
	"encoding/json"
	"strings"
)

const (
	enrichedLogName = ".cli-snippets-enriched.jsonl"
	tagsFileName    = ".cli-snippets-tags.json"
	hookBeginMarker = "cli-snippets-hook-begin"
	hookEndMarker   = "cli-snippets-hook-end"
	rowPrefixWidth  = 4
	rowCWDWidth     = 16
	rowTimeWidth    = 9
)

type richRecord struct {
	cmdText  string `json:"cmd"`
	cwd      string `json:"cwd"`
	time     int64  `json:"ts"`
	exitCode int    `json:"exit"`
}

type entry struct {
	cmdText string
	cwd     string
	time    time.Time
	tagged  bool
}

// takes in a bufio.Scanner as the input, and that object reads a file, probably zsh history...? but
// bufio consumes line by line, need to initialize new scanner object with target file, while that scans since it's truthy we consume lines with text, and we need to increase the buffer size since these may be big
// use io.Reader for testability, basically represents anything you can pull bytes out of sequentially
func countLines(r io.Reader) int {
	scanner := bufio.NewScanner(r)
	buf := make([]byte, 1024*1024)
	scanner.Buffer(buf, 1024*1024)
	count := 0

	for scanner.Scan() {
		if scanner.Text() != "" {
			count++
		}
	}

	if err := scanner.Err(); err != nil {
		fmt.Println(err)
	}
	return count
}

func main() {
	if len(os.Args) > 1 {
		switch os.Args[1] {

// remember the below for apending, this will be for the enriched history and probably for the other file as well with history, running record

		// f, err := os.OpenFile(path,
		// 	os.O_APPEND|os.O_CREATE|os.O_WRONLY,
		// 	0o644)
		// if err != nil {
		// 	return
		// }
		// defer func() { _ = f.Close() }()
		case "append":
			fmt.Println("case append not implemented yet")
			return
		case "fzf-list":
			fmt.Println("case fzf-list not implemented yet")
		case "install":
			fmt.Println("case install not implemented yet")
			return
		}
	}
	fmt.Println("no arg provided")

	n := countLines(strings.NewReader("a\nb\n\nc\n"))
	fmt.Println(n) // 3 (blank line skipped)
}
