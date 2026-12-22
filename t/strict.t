# vi:set ft= ts=4 sw=4 et fdm=marker:

# form_input_strict hands out values only from a body that parses
# cleanly, and set_form_input only for a field that is sent once.

use lib 'lib';
use Test::Nginx::Socket;

plan tests => repeat_each() * 3 * blocks();

no_long_string();

run_tests();

__DATA__

=== TEST 1: a clean body reads as without the switch
--- config
    location /t {
        form_input_strict on;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=a%20b&x=1
--- response_body
[a%20b|ok]
--- no_error_log
[error]



=== TEST 2: a broken escape anywhere empties every variable
--- config
    location /t {
        form_input_strict on;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=value&x=%G1
--- response_body
[|bad_encoding]
--- no_error_log
[error]



=== TEST 3: a multipart fault behind the field empties it as well
--- config
    location /t {
        form_input_multipart on;
        form_input_strict on;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request eval
"POST /t\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"data\"\r\n"
. "\r\n"
. "value\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"late\"\r\n"
. "\r\n"
. "never closed"
--- response_body
[|bad_multipart]
--- no_error_log
[error]



=== TEST 4: urlencoded: a field sent twice is refused
--- config
    location /t {
        form_input_strict on;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=first&x=1&data=second
--- response_body
[|duplicate]
--- no_error_log
[error]



=== TEST 5: urlencoded: also when the two differ in case only
--- config
    location /t {
        form_input_strict on;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
DATA=a&data=b
--- response_body
[|duplicate]
--- no_error_log
[error]



=== TEST 6: multipart: a field sent twice is refused
--- config
    location /t {
        form_input_multipart on;
        form_input_strict on;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request eval
"POST /t\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"Data\"\r\n"
. "\r\n"
. "first\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"data\"\r\n"
. "\r\n"
. "second\r\n"
. "--X--\r\n"
--- response_body
[|duplicate]
--- no_error_log
[error]



=== TEST 7: multi still collects every occurrence
--- config
    location /t {
        form_input_strict on;
        set_form_input_multi $tags tag;
        set $s $form_input_status;
        array_join ',' $tags;
        echo "[$tags|$s]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
tag=a&tag=b
--- response_body
[a,b|ok]
--- no_error_log
[error]



=== TEST 8: a second occurrence outranks a first one that is too long
--- config
    location /t {
        form_input_strict on;
        form_input_max_field_size 3;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=toolong&data=ok
--- response_body
[|duplicate]
--- no_error_log
[error]



=== TEST 9: one occurrence that is too long
--- config
    location /t {
        form_input_strict on;
        form_input_max_field_size 3;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=toolong&x=1
--- response_body
[|field_too_long]
--- no_error_log
[error]



=== TEST 10: the switch is inherited from the http block
--- http_config
    form_input_strict on;
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=a&data=b
--- response_body
[|duplicate]
--- no_error_log
[error]



=== TEST 11: and can be switched off again below
--- http_config
    form_input_strict on;
--- config
    location /t {
        form_input_strict off;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=a&data=b
--- response_body
[a|ok]
--- no_error_log
[error]
