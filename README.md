# Neural Trace

Neural Trace is an interactive Bash-based CLI tool that performs local system reconnaissance and translates raw OS signals (processes, network activity, open ports, uptime, etc.) into understandable security insights with guided recommendations.

## Demo

![Nueral Trace Screenshot](capture_neural-trace.png)

## Setup & Run

```bash
git clone https://github.com/brittneyleighb/neural-trace.git
cd neural-trace
sudo apt update
sudo apt install jq curl ufw
chmod +x neural-trace.sh
./neural-trace.sh
```

## Commands

- `scan` — run system reconnaissance  
- `show` — display latest report  
- `ports` — show open ports  
- `secure` — run security checks and offer fixes  
- `analyze` — AI-based analysis (optional)  
- `ask` — ask AI questions about the system  
- `help` — show commands  
- `exit` — quit  

## Offline Embers replay

Type `replay` at the prompt or run these examples from the shell.

```bash
bash neural-trace.sh replay
bash neural-trace.sh replay - - -
bash neural-trace.sh replay 7 7 99
```

Three synthetic jobs arrive together in order 9, 4, 7. Each needs one tick.
Each hint is a positive ID of up to nine digits or `-` for silence.
A missing or unavailable suggestion selects the first waiting job.
The default example suggests 4 once. Job 9 waits one extra tick and
job 7 keeps its place relative to 9. The baseline column shows the
all-silent run from the same starting state.

This small example follows the [Embers scheduling experiment](https://github.com/bit-foundry-labs/embers-kernel/pull/130).
It has no live trace input, preemption, budget exhaustion or model calls.
The shell replay path skips startup and does not read or write system reports.
Run `bash tests/replay.sh` for the offline checks.

## AI Add-On (Optional)
Neural Trace can use AI for analysis. To enable it, set your OpenAI API key as an environment variable before running the tool:

```bash
export OPENAI_API_KEY="your_api_key_here"
./neural-trace.sh
```

This only lasts for your current terminal sesson. Do not hardcode your API key into the script and never commit your API key to Github.

## Notes

- Tested on Kali Linux (should work on Debian-based systems)  
- Does not apply system changes without user confirmation  
- Designed as a learning tool to bridge system data → interpretation → actionable insight  
