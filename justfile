set shell := ["bash", "-euo", "pipefail", "-c"]
set quiet
set fallback
set default-list

# Install dependencies
[group('development')]
install *args:
    bundle install {{ args }}

# Build the site into _site
[group('development')]
build *args:
    bundle exec jekyll build {{ args }}

# Run the development server
[group('development')]
serve *args:
    bundle exec jekyll serve {{ args }}

# List accounts the auto-moderator suspended since the last call
[group('moderation')]
[script('python3')]
bans n="":
    import re
    from pathlib import Path

    log = Path("{{ justfile_directory() }}/bin/report_log.txt")
    pointer = log.with_name("report_log_seen.txt")
    repeat = int("{{ n }}" or 0)
    line_re = re.compile(
        r"^(?:(\S+ \S+):\d\d,\d+ - INFO - )?Suspended account (\S+)(?: \(\d+\))?"
        r" based on reports (\d+)[\d, ]* with comment: (.*?)\.?$"
    )

    data = log.read_bytes()
    offset = int(pointer.read_text()) if pointer.exists() else 0
    if repeat or offset > len(data):
        offset = 0
    bans = [m.groups() for line in data[offset:].decode().splitlines() if (m := line_re.match(line))]
    if repeat:
        bans = bans[-repeat:]
    width = max((len(acct) for _, acct, _, _ in bans), default=0)
    for timestamp, acct, report, reason in bans:
        print(f"{timestamp or '-':<16}  https://chaos.social/admin/reports/{report}  {acct:<{width}}  {reason}")
    if not bans:
        print("No new suspensions.")
    if not repeat:
        pointer.write_text(str(len(data)))
