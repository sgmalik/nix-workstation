NAME := cli-snippets
BIN := $(HOME)/scripts/cli-snippets

.PHONY: build run install install-bin test lint clean

build:
	go build -o $(NAME) .

run:
	./$(NAME)

install: build
	mkdir -p $(dir $(BIN))
	cp $(NAME) $(BIN)
	$(BIN) install

install-bin: build
	mkdir -p $(dir $(BIN))
	cp $(NAME) $(BIN)

test:
	go test ./...

lint:
	golangci-lint run

clean:
	rm -f $(NAME)
