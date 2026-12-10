# Frame ancestors (see docker/README.md, "Shown inside another page"):
# FRAME_ANCESTORS -> the CSP's frame-ancestors, the sites allowed to show the
# viewer in a frame of theirs (a dashboard tile, for example). Without it,
# only the viewer itself may ('self').
#
# FRAME_ANCESTORS="http://appassets.androidplatform.net https://dash.example"
# Entries are origins (scheme, host, optional port; no path), separated by
# ";" or white space. A host must be a name or an IPv4 address (a frame
# policy cannot name an IPv6 address), a port 1-65535. A bad entry is
# skipped with a warning naming its place in the list and the reason; "*"
# and schemes other than http(s) are refused, so the setting can only ever
# name sites.

_fa_out=$(
  FRAME_ANCESTORS=${FRAME_ANCESTORS:-} LC_ALL=C awk '
    function skip(i, why) { printf "frame-ancestors: skipped entry %d: %s\n", i, why > "/dev/stderr" }
    BEGIN {
      n = split(ENVIRON["FRAME_ANCESTORS"], entries, /[;[:space:]]+/)
      k = 0; list = ""
      for (i = 1; i <= n; i++) {
        o = tolower(entries[i])
        if (o == "") continue
        sub(/\/$/, "", o)                   # "https://dash.example/" is the same site
        if (o !~ /^https?:\/\//) { skip(i, "not an http(s) origin"); continue }
        if (o ~ /^https?:\/\/\[/) { skip(i, "a frame policy cannot name an IPv6 address; use a host name"); continue }
        if (o !~ /^https?:\/\/[a-z0-9.-]+(:[0-9]+)?$/) { skip(i, "not scheme://host[:port] (no path, user name or password)"); continue }
        if (match(o, /:[0-9]+$/)) {
          port = substr(o, RSTART + 1)
          sub(/^0+/, "", port)
          if (port == "" || length(port) > 5 || port + 0 > 65535) { skip(i, "port out of range (1-65535)"); continue }
          o = substr(o, 1, RSTART) port
        }
        print o; k++; list = list " " o
      }
      if (k) printf "frame-ancestors: the viewer may be framed by self%s\n", list > "/dev/stderr"
    }'
)
for _fa_origin in $_fa_out; do
  csp_ancestor "$_fa_origin"
done
unset _fa_out _fa_origin
