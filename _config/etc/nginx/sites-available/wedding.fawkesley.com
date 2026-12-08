# To acquire the TLS cert:
#
# $ certbot certonly --nginx -d wedding.fawkesley.com
#
# Note that certbot records nginx as the installer. On renewal it automatically reloads nginx.

server {
  listen 80;
  listen  [::]:80;
  server_name wedding.fawkesley.com;

  location /.well-known/acme-challenge/ {
    # For the letsencrypt "webroot" plugin
    # http://letsencrypt.readthedocs.org/en/latest/using.html#webroot
    #
    # $ certbot certonly --webroot -w /etc/letsencrypt/fake-webroot -d wedding.fawkesley.com --deploy-hook 'service nginx reload'
    
    root /etc/letsencrypt/fake-webroot;
  }

  location / {
    # Redirect everything else from HTTP to HTTPS
    return 301 https://$host$request_uri;
  } 
}

server {
    listen 443 ssl;
    listen [::]:443 ssl;
    server_name wedding.fawkesley.com;

    root /var/www/wedding.fawkesley.com;

    ssl_certificate           /etc/letsencrypt/live/wedding.fawkesley.com/fullchain.pem;
    ssl_certificate_key       /etc/letsencrypt/live/wedding.fawkesley.com/privkey.pem;

    # https://www.owasp.org/index.php/HTTP_Strict_Transport_Security
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains; preload";

    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;

    access_log            /var/log/nginx/wedding.fawkesley.com_access.log;
    error_log             /var/log/nginx/wedding.fawkesley.com_error.log;

    location ~* ^.+\.(css|js|png|jpg)$ {
        # Set css and js to expire in a very long time
        access_log off;
        expires 7d;
    }

    location = /apple-touch-icon.png                     { return 404; access_log off; log_not_found off; }
    location = /apple-touch-icon-precomposed.png         { return 404; access_log off; log_not_found off; }
    location = /apple-touch-icon-120x120.png             { return 404; access_log off; log_not_found off; }
    location = /apple-touch-icon-120x120-precomposed.png { return 404; access_log off; log_not_found off; }
    location = /apple-app-site-association               { return 404; access_log off; log_not_found off; }
    location = /.well-known/apple-app-site-association   { return 404; access_log off; log_not_found off; }
    location = /.well-known/assetlinks.json              { return 404; access_log off; log_not_found off; }
    location = /.well-known/dnt-policy.txt               { return 404; access_log off; log_not_found off; }
}
