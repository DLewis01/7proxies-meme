#!/bin/bash

# Temporary files
PROXY_LIST="/tmp/proxies.txt"
WORKING_PROXIES="/tmp/working_proxies.txt"
PROXYCHAINS_CONF="/etc/proxychains.conf"

# Fetch the proxy list from ProxyScrape (HTTP proxies)
curl -s "https://api.proxyscrape.com/v2/?request=displayproxies&protocol=http&timeout=1000&country=all&ssl=all&anonymity=all" -o "$PROXY_LIST"

# Ensure the proxy list was fetched
if [ ! -s "$PROXY_LIST" ]; then
    echo "Failed to retrieve proxy list."
    exit 1
fi

# Initialize working proxies file
> "$WORKING_PROXIES"

echo "Validating proxies..."

# Function to test a single proxy
test_proxy() {
    local proxy=$1
    timeout 5 curl -s --proxy "http://$proxy" http://www.google.com -o /dev/null
    if [ $? -eq 0 ]; then
        echo "$proxy" >> "$WORKING_PROXIES"
        echo "Working proxy found: $proxy"
    fi
}

# Export the function for parallel execution
export -f test_proxy
export WORKING_PROXIES

# Test proxies in parallel (adjust the number after -P for concurrency level)
cat "$PROXY_LIST" | xargs -n 1 -P 10 -I {} bash -c 'test_proxy "$@"' _ {}

# Check if we have at least 7 working proxies
PROXY_COUNT=$(wc -l < "$WORKING_PROXIES")
if [ "$PROXY_COUNT" -lt 7 ]; then
    echo "Only found $PROXY_COUNT working proxies. Need at least 7."
    exit 1
fi

# Backup existing proxychains.conf
sudo cp "$PROXYCHAINS_CONF" "${PROXYCHAINS_CONF}.bak"

# Remove existing proxy entries
sudo sed -i '/^socks5\|^http\|^socks4/d' "$PROXYCHAINS_CONF"

# Add the first 7 working proxies to proxychains.conf
echo "Updating $PROXYCHAINS_CONF with 7 working proxies..."
head -n 7 "$WORKING_PROXIES" | while read proxy; do
    sudo bash -c "echo 'http $proxy' >> $PROXYCHAINS_CONF"
done

echo "ProxyChains configuration updated successfully."

# Clean up temporary files
rm "$PROXY_LIST" "$WORKING_PROXIES"
