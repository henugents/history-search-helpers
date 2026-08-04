# history-search-helpers

Small bash helpers for timestamped shell history with a short dedupe window. The entry point is a `.bashrc` snippet; commands land in a TSV index and can be searched without replacing `Ctrl-R` for everyone.

## What it does
- Appends command text with an epoch timestamp to `~/.bash_history.tsv`.
- Skips exact duplicates found in the last 40 entries.
- Ignores configured no-op commands such as `ls`, `cd`, and `pwd`.
- Keeps the native `~/.bash_history` untouched.
- Search prints `YYYY-MM-DD HH:MM  command` and stops at a limit.

## Setup
Clone the repo and point the config at your index:

```sh
git clone https://github.com/henugents/history-search-helpers.git
cd history-search-helpers
mkdir -p ~/.config/hsearch
cp config/history.yaml ~/.config/hsearch/history.yaml
```

Add the snippet to `~/.bashrc`:

```sh
source ~/path/to/history-search-helpers/bashrc.snippet
```

## Usage
```sh
hsearch add 'git status --short'
hsearch search 'git'
hsearch import ~/.bash_history
```

## Caveats
- The index is plain TSV; back it up like any other shell history.
- Dedupe is window-based, not global.
- Search regexes follow awk syntax.
- `import` replays commands in file order and respects the ignore list.

## Tests
```sh
bash tests/run_tests.sh
```
