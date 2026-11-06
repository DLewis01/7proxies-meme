Making memes a reality.


Good luck, I'm behind 7 proxies!


Steps:
Install ProxyChains:

sudo apt-get install proxychains

Edit ProxyChains configuration: The configuration file is typically located at /etc/proxychains.conf. Open it in an editor:


Configure the Proxy Chain: Open /etc/proxychains.conf and add your seven proxies
sudo nano /etc/proxychains.conf

Add your proxies: In the configuration file, you'll find a section for proxy servers. You can specify multiple proxies like this:

socks5 127.0.0.1 9050  # Example: TOR
http   proxy1.example.com 8080
socks4 proxy2.example.com 1080
socks5 proxy3.example.com 1080
http   proxy4.example.com 8080
socks5 proxy5.example.com 1080
socks5 proxy6.example.com 1080
socks5 proxy7.example.com 1080


Launch the Browser with ProxyChains: You can start your browser with ProxyChains:

proxychains firefox
or
proxychains google-chrome




But what have you written, Darryl?
I've automated the troublesome part of fetching the proxies and adding them to the configuration!

Below is the Bash script that automates the process of:

Fetching a list of proxies from ProxyScrape.

Validating each proxy to ensure it's working.

Selecting seven working proxies.

Updating your /etc/proxychains.conf file with these proxies.

Note: This script requires curl and sudo privileges to modify system files. Ensure you have the necessary permissions before running it.


Bash Script: update_proxychains.sh

----------------------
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


--
How to Use the Script
Save the Script: Copy the above script into a file named update_proxychains.sh.

Make It Executable:

chmod +x update_proxychains.sh
Run the Script with Sudo:

sudo ./update_proxychains.sh
This script will:

Fetch a list of HTTP proxies from ProxyScrape.

Validate each proxy by attempting to access http://www.google.com.

Select the first seven proxies that respond successfully.

Update your /etc/proxychains.conf file with these proxies.

Important Notes
Proxy Types: This script uses HTTP proxies. If you prefer SOCKS4 or SOCKS5 proxies, modify the curl URL accordingly:

For SOCKS4:

https://api.proxyscrape.com/v2/?request=displayproxies&protocol=socks4&timeout=1000&country=all
For SOCKS5:

https://api.proxyscrape.com/v2/?request=displayproxies&protocol=socks5&timeout=1000&country=all
ProxyChains Configuration: Ensure that your /etc/proxychains.conf is set to use the appropriate chain type. For strict chaining (where all proxies must be used in order), ensure the following line is uncommented:

strict_chain
And comment out other chain types like dynamic_chain or random_chain.

Testing: After updating, you can test your proxy chain by running:

proxychains curl http://www.google.com
