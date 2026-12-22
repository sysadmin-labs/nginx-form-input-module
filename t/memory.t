# vi:set ft= ts=4 sw=4 et fdm=marker:

# form_input_max_body_size has to keep a large body out of memory, not
# just out of the variables.  The evidence is the allocator: a build
# with --with-debug, which ci/build.sh always makes, logs every malloc
# behind a pool allocation as "malloc: <address>:<size>" at debug level.
# Without the limit the module copies a body that nginx spilled to a
# temporary file back into one allocation of exactly the body's length,
# and the log shows it.  With the limit no allocation of a million bytes
# or more is made anywhere in the request.

use lib 'lib';
use Test::Nginx::Socket;

plan tests => repeat_each() * 4 * blocks();

no_long_string();

our $len = 2_000_000;
our $body = "data=" . ("a" x $len);

our $chunked = "";
for (my $i = 0; $i < length($body); $i += 65536) {
    my $chunk = substr($body, $i, 65536);
    $chunked .= sprintf("%x\r\n%s\r\n", length($chunk), $chunk);
}
$chunked .= "0\r\n\r\n";

our $chunked_head = "POST /t HTTP/1.1\r\n"
    . "Host: localhost\r\n"
    . "Connection: close\r\n"
    . "Content-Type: application/x-www-form-urlencoded\r\n"
    . "Transfer-Encoding: chunked\r\n"
    . "\r\n";

our $multipart = "--X\r\n"
    . "Content-Disposition: form-data; name=\"data\"\r\n"
    . "\r\n"
    . ("a" x $len) . "\r\n"
    . "--X--\r\n";

run_tests();

__DATA__

=== TEST 1: without a limit the body is copied into memory whole
--- config
    location /t {
        client_body_buffer_size 16k;
        client_max_body_size    4m;
        set_form_input $data;
        echo "[$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request eval
"POST /t\n" . $::body
--- log_level: debug
--- response_body
[ok]
--- error_log eval
qr/malloc: [0-9A-Fa-f]+:2000005\b/
--- no_error_log
[error]



=== TEST 2: with a limit and a Content-Length the body is not read at all
--- config
    location /t {
        client_body_buffer_size 16k;
        client_max_body_size    4m;
        form_input_max_body_size 64k;
        set_form_input $data;
        echo "[$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request eval
"POST /t\n" . $::body
--- log_level: debug
--- response_body
[too_large]
--- no_error_log eval
[qr/malloc: [0-9A-Fa-f]+:\d{7,}/, "http form_input start to read client request body"]



=== TEST 3: without a limit a chunked body is copied whole as well
--- config
    location /t {
        client_body_buffer_size 16k;
        client_max_body_size    4m;
        set_form_input $data;
        echo "[$form_input_status]";
    }
--- raw_request eval
$::chunked_head . $::chunked
--- log_level: debug
--- response_body
[ok]
--- error_log eval
qr/malloc: [0-9A-Fa-f]+:2000005\b/
--- no_error_log
[error]



=== TEST 4: with a limit a chunked body stays in its temporary file
--- config
    location /t {
        client_body_buffer_size 16k;
        client_max_body_size    4m;
        form_input_max_body_size 64k;
        set_form_input $data;
        echo "[$form_input_status]";
    }
--- raw_request eval
$::chunked_head . $::chunked
--- log_level: debug
--- response_body
[too_large]
--- no_error_log eval
[qr/malloc: [0-9A-Fa-f]+:\d{7,}/, "[error]"]



=== TEST 5: the same for multipart
--- config
    location /t {
        client_body_buffer_size 16k;
        client_max_body_size    4m;
        form_input_multipart on;
        form_input_max_body_size 64k;
        set_form_input $data;
        echo "[$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request eval
"POST /t\n" . $::multipart
--- log_level: debug
--- response_body
[too_large]
--- no_error_log eval
[qr/malloc: [0-9A-Fa-f]+:\d{7,}/, "http form_input start to read client request body"]
