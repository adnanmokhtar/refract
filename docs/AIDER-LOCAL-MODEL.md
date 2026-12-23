# A model on your own machine, with Aider

The model runs on your computer (llama.cpp), **Aider** edits the files, and the project's Refract setup gives the rules. Tried on a Mac mini M4 with 24 GB and `yuxinlu1/gemma-4-12B-coder-fable5-composer2.5-v1-GGUF:Q4_K_M` (about 7.4 GB).

`llama-cli` alone only chats: it cannot edit files or run git. So the model runs as a server and Aider talks to it.

---

## 1. Install (once)

With [Homebrew](https://brew.sh):

```bash
brew install llama.cpp
python -m pip install aider-install && aider-install
```

## 2. Start the model: terminal 1, leave it running

```bash
llama-server \
  -hf yuxinlu1/gemma-4-12B-coder-fable5-composer2.5-v1-GGUF:Q4_K_M \
  -ngl 999 -c 16384 --port 8080
```

The first start downloads the model; later starts use the copy. `-ngl 999` puts it on the graphics chip, `-c` is how much text it can hold. If `-hf` is not supported, download the `.gguf` file and use `-m /path/to/model.gguf`.

Check it from another terminal: `curl http://localhost:8080/v1/models` returns JSON.

## 3. Give Aider the project's rules (once per project)

Aider does not read `.claude/`. In a Claude Code session inside the project:

```
/setup-project --add-tool=aider
```

It writes `CONVENTIONS.md` (how to work here, and the names of the commands), `.aider.conf.yml` with a `read:` list, and `.aiderignore`. Without Claude Code, write the two files by hand from [the Aider adapter](../templates/tool-adapters/aider/adapter.md).

## 4. Point Aider at the model

Add to `.aider.conf.yml`:

```yaml
openai-api-base: http://localhost:8080/v1
openai-api-key: dummy        # Aider wants a value; the server ignores it
model: openai/local          # "openai/" means a server of that kind; the name is a label
edit-format: diff            # edits come out broken? use: whole
auto-commits: false
show-model-warnings: false
```

**Keep the `read:` list short.** Those files load in every session and share the 16,384 tokens with your work. If it is tight, keep `CONVENTIONS.md` and `ai/_session-digest.md`, and open the rest when you need it with `/read <file>`. With enough memory, start the server with `-c 32768`.

## 5. Work: terminal 2

```bash
cd /path/to/your/project
aider
```

---

## The model on one machine, Aider on another

On the machine with the model, add `--host 0.0.0.0` to the server and find its address with `ipconfig getifaddr en0`. On the other one:

```yaml
openai-api-base: http://192.168.1.50:8080/v1      # or http://macmini.local:8080/v1
```

`CONVENTIONS.md` and `.aider.conf.yml` stay in the project, where Aider runs.

**`0.0.0.0` opens the port to everyone on the network, with no password.** On a network you do not trust, leave it out and use a tunnel:

```bash
ssh -N -L 8080:localhost:8080 you@192.168.1.50    # then use http://localhost:8080/v1
```

---

## What to expect from a small model

| Works well | Leave for a stronger one |
|---|---|
| one file, small refactors | `/audit`, `/optimize`, `/migrate` |
| a bug fix, an endpoint, a small feature | a large feature in one go |
| building from a plan or spec you give it | work that needs many tools |

Aider runs one step after another, so work meant for several agents is slower there. It also has no hooks: nothing stops a bad edit before it happens. The checks run when you commit.

## When it does not work

| You see | Do |
|---|---|
| broken or missing edits | `edit-format: whole` |
| warnings about an unknown model | harmless: `show-model-warnings: false` |
| slow, or out of memory | a lower `-c` (8192) or a smaller version of the model |
| the rules are ignored | the files in `read:` must exist; start Aider in the project's root |
| the other machine cannot connect | `--host 0.0.0.0`, the same network, the right address, and the firewall must allow `llama-server` |
