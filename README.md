# PomoDev

A [Dux](https://github.com/duxlabs-dev) plugin (Wayland, tested on niri): a Pomodoro timer in your bar that logs study minutes per topic and shows them like a GitHub contribution graph.

- Sessions you stop early still count. Time while the laptop is asleep does not.
- 20-week heatmap, daily goal, streak, and totals per topic.
- Your history is a plain text file on your own computer. No internet needed.

![PomoDev settings, focus panel, and share card](docs/gambar/sampul.webp)

<sub>All screenshots use sample data. The panel colors follow your Dux theme. The interface and command names are in Indonesian.</sub>

## Features

### Timer in the bar
The pill shows today's total when idle, or the time left while a timer is running. Its icon changes with the state: idle, focus, paused, break.

<img src="docs/gambar/bar.webp" height="40" alt="PomoDev bar pill when idle, focusing, paused, and on a break">

### Timer panel
Type a topic and press Enter to start. When a session is completed, the break starts automatically. Every 4 full sessions, you get a longer break.

| Start | Focus |
|:---:|:---:|
| <img src="docs/gambar/mulai.webp" width="380" alt="Panel before starting, with a topic being typed"> | <img src="docs/gambar/fokus.webp" width="380" alt="Panel during a focus session"> |
| **Paused** | **Break** |
| <img src="docs/gambar/jeda.webp" width="380" alt="Panel with a paused session"> | <img src="docs/gambar/istirahat.webp" width="380" alt="Panel during a break"> |

### Heatmap, goal, and streak

The flame next to your streak burns once today counts, and stays grey until then. Its color changes with your streak: orange, then purple (30 days), red (60), pink (90), green (120), and diamond blue (150).

The last twenty weeks in five color levels. Hover over a square to see its date and duration.

<img src="docs/gambar/heatmap.webp" width="432" alt="20-week study heatmap with today's total, this week's total, and streak">

### Share card and settings

| Create a card from the panel | Set durations by the minute |
|:---:|:---:|
| <img src="docs/gambar/bagikan.webp" width="380" alt="Share page with a card preview"> | <img src="docs/gambar/pengaturan.webp" width="380" alt="Settings page for durations, goal, and sound"> |

### Terminal
The timer, history, settings, and share card also work without the panel.

<img src="docs/gambar/terminal.webp" width="560" alt="Output of the pomodev grafik command">

## Install
Requires Dux 2.0+, Python 3, and `libnotify`. The share card also needs ImageMagick 7, the JetBrains Mono font, and `wl-clipboard`.

```bash
git clone https://github.com/Devjack404/PomoDev.git
cd PomoDev
./pasang.sh
```

Then open Dux Settings > Plugins, enable **PomoDev**, and add it to your bar.

The script installs with symlinks, so keep the folder where it is. If you move it, run `./pasang.sh` again.

## Usage
| Action | Result |
|---|---|
| Left-click the pill | Open the panel |
| Right-click the pill | Start, pause, or resume. Opens the panel if no topic is set |
| Share icon in the panel | Create this week's 1080x1920 card for social media stories |
| Settings icon in the panel | Set focus, break, and daily goal durations by the minute |

A topic is required before you start, and it is cleared once the session is logged. Topics you have used are kept as quick picks, most recent first. When the panel is open with no timer running, just type a topic and press Enter to start.

A short sound plays when time is up, even in Do Not Disturb mode. You can turn it off in the panel settings.

From the terminal:

```bash
pomodev                          # status
pomodev mulai "Databases"        # start
pomodev jeda                     # pause
pomodev selesai                  # finish
pomodev grafik                   # heatmap in the terminal
pomodev catat 45 --topik English # log study time without the timer
pomodev batal-terakhir           # undo the last entry
pomodev hapus-topik "Databases"  # remove a topic, its history stays
pomodev hapus-semua-topik        # remove all topics
pomodev atur fokus_menit 37      # set focus to 37 minutes
pomodev ekspor study.csv         # export to CSV
pomodev bagikan                  # this week's card
```

niri shortcut:

```kdl
Mod+Alt+P { spawn "dms" "ipc" "call" "widget" "toggle" "pomoDev"; } // open the panel, type a topic, Enter
```

## Share card
The card shows this week's total, your streak, a square for each day, and up to 5 topics. Any extra topics are grouped, for example "Lainnya (6 materi)", meaning "Others (6 topics)". Text shrinks automatically so long topic names still fit, and you can hide topic names. Cards are saved to `Pictures/PomoDev/` and copied to the clipboard. PomoDev never uploads anything.

<img src="docs/gambar/kartu.webp" width="270" alt="Example of a weekly 1080x1920 card">

## Data
Your history lives in `~/.local/share/pomodev/sesi/`, next to the 14 most recent daily backups. It is never stored in this repo. Those backups are on the same disk, so it is a good idea to also keep a copy in a synced folder:

```bash
pomodev atur salinan_ke ~/Documents/MyVault/PomoDev
```

The parent folder must already exist. This copy only ever grows, so it is not overwritten if the original data is lost.

To restore your history:

- **From the synced copy:** copy `pomodev-<year>.jsonl` to `~/.local/share/pomodev/sesi/<year>.jsonl`.
- **From a daily backup:** copy the files from `cadangan/<date>/` to `sesi/`.

Design notes (in Indonesian): [docs/RANCANGAN.md](docs/RANCANGAN.md).

## Mascot
<img src="docs/gambar/rano.webp" width="640" alt="Rano's five poses: idle, focus, paused, break, and celebrating">

Rano, a baby whale shark from Cenderawasih Bay in Papua, changes pose with the timer: idle, focus, paused, break, and celebrating a completed session. He only moves while the panel is open, and stays still if Dux is set to reduce motion.

The sprites in `assets/sprite` are built from 2x2 images in `assets/rano` (not included in this repo) with `python3 alat/buat_sprite.py`, which needs ImageMagick and numpy.

## Tests
```bash
python3 -m unittest discover -s tests
```

## License
MIT
