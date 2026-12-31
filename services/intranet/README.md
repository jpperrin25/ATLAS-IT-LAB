# ATLAS intranet

Original lightweight static page: index.html. The nginx role copies it to /var/www/atlas-intranet and serves it as intranet.atlas.test on 192.168.56.10:80. No external dependencies or personal data. DNS is supplied by the isolated atlas.test dnsmasq zone. The client and server probe timers check HTTP and DNS independently.
