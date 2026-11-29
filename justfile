# SPDX-FileCopyrightText: 2025-2026 Sayantan Santra <sayantan.santra689@gmail.com>
# SPDX-License-Identifier: GPL-3.0

clean:
    @echo "Cleaning up..."
    rm -rf "/tmp/personal-website/"

minify:
    rm -rf "/tmp/personal-website/"
    @echo "Minifying resources..."
    minify -rs "${PWD}/" -o "/tmp/personal-website/"
    find "/tmp/personal-website/" -type f -regextype egrep -not -regex '.+\.(html|js|css|svg|ico|png|webp|jpg)' -delete
    @bust_html_assets_cache.py /tmp/personal-website

deploy: minify
    @echo "Deploying website for public access..."
    rsync -aAXhP --delete "/tmp/personal-website/" "vps-rsync:/srv/admin/personal-website/"

purge-cache:
    #!/bin/sh
    set -eu

    token="$(< "$XDG_CONFIG_HOME/cloudflare_cache_purge_token")"
    zone_id="$(curl -fsS \
        -H "Authorization: Bearer $token" \
        "https://api.cloudflare.com/client/v4/zones?name=sayantansantra.com" \
        | jq -r '.result[0].id // empty')"

    if [ -z "$zone_id" ] || [ "$zone_id" = "null" ]; then
        echo "Failed to find Cloudflare zone for sayantansantra.com" >&2
        exit 1
    fi
    response="$(curl -fsS \
        -X POST \
        "https://api.cloudflare.com/client/v4/zones/$zone_id/purge_cache" \
        -H "Authorization: Bearer $token" \
        -H "Content-Type: application/json" \
        --data '{"hosts":["about.sayantansantra.com"]}')"
    if ! printf '%s\n' "$response" | jq -e '.success == true' >/dev/null; then
        echo "Cloudflare cache purge failed:" >&2
        printf '%s\n' "$response" | jq . >&2
        exit 1
    fi

    echo "Cloudflare cache purged for about.sayantansantra.com"

publish:
    just deploy
    just clean
    just purge-cache
    @echo "Done!"
