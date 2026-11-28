# config-guix — Polaris v9

`~/dotfiles/config-guix` for `don@polaris` — Tuxedo Polaris 17 — Stevensville, MI — GNU Guix System — Emacs 31.1.

One Org file builds the whole machine.

Repo: `github.com/opendrs53now/config-guix`
Local: `~/dotfiles/config-guix/` — not `~/dotfiles/`
Former name: `guix-config` — renamed to `config-guix` to match the folder.

## Machine

- `Linux polaris 7.3.4 #1 SMP PREEMPT_DYNAMIC 1 x86_64 GNU/Linux`
- AMD Renoir + NVIDIA RTX 2060 Mobile — hybrid — `amdgpu` + `nvidia` — both visible
- 1920x1080@144Hz laptop + Samsung 32"@60Hz right — Mirror Off — XFCE + LightDM + X11 + LUKS
- Emacs 31.1 + wheatgrass + The Perfect Setup — Scheme 80.1% / Elisp 13.1% / Shell 6.8%
- Prompt `u@h w λ` — Menu key 135 → `Greek_lambda` — gammastep `42.015277:-86.505 5500:3500`

## Source

`config.org` is truth. It tangles:

- `config.scm` — System
- `home.scm` — Home — SSH agent `/run/user/1000/ssh-agent/socket` — GitHub `id_ed25519_github` — Brave Flatpak
- `init.el` — Emacs — Guix `home-files-service-type` `local-file "init.el"` → `~/.emacs.d/init.el` → `/gnu/store/...-init.el`

Edit workflow:
- Edit `config.org` → `C-c C-s` to save → `C-c C-v t` to tangle → `sudo guix system reconfigure` + `guix home reconfigure` → `cd ~/dotfiles/config-guix` → `git diff` clean.

Note: Emacs reads the store copy of `init.el`. Tangle alone is not enough — you must reconfigure for Emacs to see it. `C-c C-s` saves `config.org`, it does not update Emacs.

Current sync — Nov 28, 2026:
- ACP Menu live — `C-c o m` → `[3]` → `s/p/q`, Guile agent in Guix container, EIGEN search verified
- Blocks 1-10 held in `config.org` + ACP
- `79be54b` — `config.org: sync Blocks 1-10 + OrgCube Menu box`
- `4c047ea` — `config.scm + init.el: tangle from config.org 79be54b`

## Security — Public / Private + YubiCube

- **YubiCube — planned / shelved, not built yet:**
    - YubiKey connects to OrgCube as YubiCube.
    - AI / ACP agent is delimited to **public areas** of disk memory by default — `~/OrgCube/` public notes, inbox,   history.org acp-trace.log.
    - Broader access to filesystem and encrypted disk areas require permission verified by YubiKey touch.

## Does

**Sees.** Dual monitors declared in System, no xrandr scripts.

**Remembers.** OrgCube is Emacs extensibility and a new home for AI. It turns Emacs into the durable layer for AI tutorials, notes, and chat capture, for now.

OrgCube v6 2026-11-05 → v9 2026-11-19 → Blocks 1-10 sync 2026-11-25 → ACP Menu live 2026-11-28:

- `C-c o p` → `~/OrgCube/inbox/inbox.org` — inbox lives at root for prototype
- `C-c o c` → clear inbox
- `C-c o m` → OrgCube Menu — Polaris λ — Don
        - UI Menu is self explanatory. No manual needed to use it.
        - `File: /home/don/OrgCube/inbox/inbox.org`
        - `Format a page:defaults =  Font: DejaVu Sans  Size: 16 pt  Margins: 0.75in`
        - `Orientation: portrait or landscape  Table Fit: wrap or shrink
        - `[1] Copy Chat Dialogs — WhatsApp working prototype -- / Discord / Mastodon / Open WebUI — Not built yet`
        - `[2] Files and Documents Processing — Load file / Format page / Make PDF`
                - In Files box: `l` = load file, `f` = change format, `p` = make PDF
                - PDF: extarticle 8-20pt, DejaVu, xelatex, strips `#+LATEX_CLASS` / `#+OPTIONS` only, keeps `#+LATEX_HEADER`, wrap vs shrink table-fit, 2x xelatex runs, cleanup to `.org` / `.tex` / `.pdf` only
                - Emacs makes PDF only. No printing from Emacs.
                
        - `[3] ACP Menu — Agent Client Protocol — Guile agent in Guix container`
                - Menu header: `OrgCube Menu — Polaris λ — Don`
                - ACP sub-menu header: `[3] ACP Menu — Agent Client Protocol`
                - Status line:
                        - `Status: RUNNING — orgcube-1` when alive
                        - `Status: STOPPED — no session` when not started
                - Keys in ACP Menu: `s/p/q = ACP  b = back  Q = quit + stop`
                - Keys in Main Menu: `1 = Chats  2 = Files  3 = ACP  q = quit`
                - `s` = start agent (`C-c o a s`)
                - `p` = prompt agent (`C-c o a p`)
                - `q` = stop agent (`C-c o a q`)
                - `b` = back to main Menu, `Q` = quit + stop
                - `C-c o a r` = rewrite `acp-agent.scm` from template, no start
                - `C-c o a s` = rewrite + start agent
                - Regenerate = rewrite template file. `r` does just that step. `s` does that step plus start.
                - Safe workflow: `r` → `s` → `p`. Or just `s` alone if you have not hand-edited `acp-agent.scm` — `s` will regenerate it for you anyway.
- `C-c o e` → xelatex DejaVu → `PDF file produced.` clean — keeps inbox at root, moves pdf/tex/txt to `exports/`

- **What is EIGEN search and memory?**
        - EIGEN is OrgCube's search. No embeddings, no vector DB, no cloud.
        - It scans your `~/OrgCube/` Org files for the words in your prompt and counts hits.
        - `EIGEN 0 hits` does not mean failure — it means the search ran and found nothing. `EIGEN 3 hits` means 3 matching lines.
        - Memory is the files themselves. The agent does not remember in RAM across restarts — it re-reads disk every prompt.
        - Durable memory = 3 files:
                - `~/OrgCube/inbox/inbox.org` — short-term, what you just copied / captured
                - `~/OrgCube/history.org` — long-term, every ACP prompt + result, Detroit localtime
                - `~/OrgCube/acp-trace.log` — machine log, UTC, for debugging
        - That is why OrgCube is the durable layer: if Emacs closes, if the agent stops, if the machine reboots, the memory is still in `~/OrgCube/` as plain Org text.
        
- **ACP — how it works:**
        - Emacs talks JSON-RPC to a Guile agent running in `guix shell --container --network`
        - Agent searches `~/OrgCube/` via EIGEN, returns hits
        - Two logs, two timezones, on purpose:
                - `~/OrgCube/acp-trace.log` — machine log, UTC (`gmtime`) — `prompt=[TestTZ] hits=0`
                - `~/OrgCube/history.org` — human log, Detroit localtime — `* 2026-11-28 09:24:06 ACP prompt`
        - Verified 2026-11-28: `C-c o a p` → `TestTZ` → `EIGEN 0 hits`, history entry added, no crash
        - `TestTZ` = dummy string, 0 hits is correct — it proves search ran
        
- **Automating copy/paste for chatbox capture prototype — USER-COPY ONLY:**
                - `C-c o w` → START watcher box — `(interactive)` — 0.5s delay / 1s repeat
                - `C-c o W` → STOP watcher box — split from w, fixes `STARTED BLOCK=2` toggle bug
                - No auto-start. Box is created on first manual `C-c o w`.
                - Captures every user COPY to `~/OrgCube/inbox/inbox.org` — 2082 lines → 12 lines / 250 bytes verified
                - Works with WhatsApp For Linux dropdown Copy — PRIMARY + CLIPBOARD + last-clip dedup
                - 150k cap prevents inbox-into-inbox flood
                - Guards: blocks `#+TITLE: OrgCube Inbox` and `% Created (% inbox.tex)` latex recursion
                - Fix: stale-buffer after `C-c o c` — now forces `revert-buffer` so disk == buffer
                
- Fixed in v6: lexical-binding col0, mv bug, Xmodmap load-file → shell-command, ox-latex truncation
- Fixed in v8.6.8: backups in `~/OrgCube/inbox/.bak/` — 139k / 127k verified — copied to `/home/don/AI_tutorials_text/Building_OrgCube/` then rm -rf .bak to keep tidy for future work
- Exports: `pandoc file.org -o file.pdf` + `chmod 444 *.pdf` → readable but not writable — opens in okular / evince — `*.org` stays 644 editable in Emacs

**Breathes.** `eye-relief.sh` gammastep — `flatpak/sync.sh` 10 apps — fixes `WEBKIT_DISABLE_DMABUF_RENDERER=1`.

**Fixes.** `00-fix-pulse-runtime.desktop` — `/run/user/1000` perms.

## Adjacent

`opendrs53now/docs` — GPL-3.0 — games that run here:

- `eigencube/` — v9 final `live.scm`
- `pong/` — v1 — eigencube v8.5.1 + raylib 5.5 + Guile — no submodules

OS here. Games next door. AI tutorials in `AI_tutorials_text/Building_OrgCube/` — pdf 444 readable.

## Layout

`config.org` → `config.scm` / `home.scm` / `init.el` + `channels.scm` + `my-packages/` + `orgcube/` + `Xmodmap` + `flatpak/` + `AI_tutorials_text/Building_OrgCube/`

Git repo is `~/dotfiles/config-guix/` — not `~/dotfiles/`.

config.org Single Source of Truth — Updated 2026-11-28 — v9 Guix owns init.el — GPL-3.