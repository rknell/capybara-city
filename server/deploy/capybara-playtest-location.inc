location = /api/capybara-playtest/v1/usage {
    access_log off;
    error_log /dev/null crit;
    limit_req zone=capybara_playtest burst=30 nodelay;
    limit_req_status 429;
    client_max_body_size 1k;
    client_body_timeout 10s;
    limit_except POST { deny all; }
    proxy_pass http://127.0.0.1:8764;
    proxy_connect_timeout 2s;
    proxy_read_timeout 10s;
    proxy_set_header X-Real-IP "";
    proxy_set_header X-Forwarded-For "";
    proxy_set_header Cookie "";
}
