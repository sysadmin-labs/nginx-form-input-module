# vi:set ft= ts=4 sw=4 et fdm=marker:

# form_input_max_body_size, form_input_max_fields and
# form_input_max_field_size.  A bound that is crossed leaves the variable
# empty and says which one it was in $form_input_status.

use lib 'lib';
use Test::Nginx::Socket;

plan tests => repeat_each() * 3 * blocks();

no_long_string();

run_tests();

__DATA__

=== TEST 1: max_fields: exactly as many fields as allowed
--- config
    location /t {
        form_input_max_fields 3;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
a=1&b=2&data=3
--- response_body
[3|ok]
--- no_error_log
[error]



=== TEST 2: max_fields: one more refuses the whole body
--- config
    location /t {
        form_input_max_fields 3;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=1&b=2&c=3&d=4
--- response_body
[|too_many_fields]
--- error_log
has more than 3 fields



=== TEST 3: max_fields: empty pairs are no fields, a bare name is one
--- config
    location /t {
        form_input_max_fields 3;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
&&flag&&b=2&&data=3&&
--- response_body
[3|ok]
--- no_error_log
[error]



=== TEST 4: max_fields: a bare name counts against the limit
--- config
    location /t {
        form_input_max_fields 2;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
flag&b=2&data=3
--- response_body
[|too_many_fields]
--- no_error_log
[error]



=== TEST 5: max_fields: multi hands out an empty array
--- config
    location /t {
        form_input_max_fields 2;
        set_form_input_multi $tags tag;
        set $s $form_input_status;
        array_join ',' $tags;
        echo "[$tags|$s]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
tag=a&tag=b&tag=c
--- response_body
[|too_many_fields]
--- no_error_log
[error]



=== TEST 6: max_fields: multipart counts every part, file parts included
--- config
    location /t {
        form_input_multipart on;
        form_input_max_fields 2;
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
. "Content-Disposition: form-data; name=\"up\"; filename=\"a\"\r\n"
. "\r\n"
. "file\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"c\"\r\n"
. "\r\n"
. "3\r\n"
. "--X--\r\n"
--- response_body
[|too_many_fields]
--- no_error_log
[error]



=== TEST 7: max_fields: multipart within the limit
--- config
    location /t {
        form_input_multipart on;
        form_input_max_fields 2;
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
. "Content-Disposition: form-data; name=\"up\"; filename=\"a\"\r\n"
. "\r\n"
. "file\r\n"
. "--X--\r\n"
--- response_body
[value|ok]
--- no_error_log
[error]



=== TEST 8: max_fields outranks a broken escape
--- config
    location /t {
        form_input_max_fields 1;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=%zz&x=1
--- response_body
[|too_many_fields]
--- no_error_log
[error]



=== TEST 9: max_field_size: a value of exactly the limit
--- config
    location /t {
        form_input_max_field_size 5;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=12345
--- response_body
[12345|ok]
--- no_error_log
[error]



=== TEST 10: max_field_size: one byte more
--- config
    location /t {
        form_input_max_field_size 5;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=123456
--- response_body
[|field_too_long]
--- no_error_log
[error]



=== TEST 11: max_field_size: the value is measured as it was sent
--- config
    location /t {
        form_input_max_field_size 5;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=%41%42
--- response_body
[|field_too_long]
--- no_error_log
[error]



=== TEST 12: max_field_size: a long field nobody asks for does not matter
--- config
    location /t {
        form_input_max_field_size 5;
        set_form_input $data;
        set $s $form_input_status;
        set_form_input $long;
        echo "[$data|$s|$long|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
long=0123456789&data=short
--- response_body
[short|ok||field_too_long]
--- no_error_log
[error]



=== TEST 13: max_field_size: only the occurrence that is handed out counts
--- config
    location /t {
        form_input_max_field_size 5;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=short&data=0123456789
--- response_body
[short|ok]
--- no_error_log
[error]



=== TEST 14: max_field_size: multi refuses all occurrences for one
--- config
    location /t {
        form_input_max_field_size 5;
        set_form_input_multi $tags tag;
        set $s $form_input_status;
        array_join ',' $tags;
        echo "[$tags|$s]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
tag=a&tag=0123456789&tag=b
--- response_body
[|field_too_long]
--- no_error_log
[error]



=== TEST 15: max_field_size: multipart
--- config
    location /t {
        form_input_multipart on;
        form_input_max_field_size 5;
        set_form_input $data;
        set $s $form_input_status;
        set_form_input $short;
        echo "[$data|$s|$short|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request eval
"POST /t\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"data\"\r\n"
. "\r\n"
. "123456\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"short\"\r\n"
. "\r\n"
. "12345\r\n"
. "--X--\r\n"
--- response_body
[|field_too_long|12345|ok]
--- no_error_log
[error]



=== TEST 16: max_field_size: a file part larger than the limit is no field
--- config
    location /t {
        form_input_multipart on;
        form_input_max_field_size 5;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request eval
"POST /t\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"up\"; filename=\"a\"\r\n"
. "\r\n"
. ("f" x 4096) . "\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"data\"\r\n"
. "\r\n"
. "value\r\n"
. "--X--\r\n"
--- response_body
[value|ok]
--- no_error_log
[error]



=== TEST 17: max_field_size outranks a broken escape elsewhere
--- config
    location /t {
        form_input_max_field_size 2;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=long&x=%
--- response_body
[|field_too_long]
--- no_error_log
[error]



=== TEST 18: max_body_size: a body of exactly the limit
--- config
    location /t {
        form_input_max_body_size 10;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=12345
--- response_body
[12345|ok]
--- no_error_log
[error]



=== TEST 19: max_body_size: one byte more, announced by Content-Length
--- config
    location /t {
        form_input_max_body_size 10;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=123456
--- response_body
[|too_large]
--- error_log
request body of 11 bytes exceeds form_input_max_body_size



=== TEST 20: max_body_size: the body stays for the handler to read
--- config
    location /t {
        form_input_max_body_size 10;
        set_form_input $data;
        echo_read_request_body;
        echo "[$data|$form_input_status|$request_body]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=123456
--- response_body
[|too_large|data=123456]
--- no_error_log
[error]



=== TEST 21: max_body_size: multi hands out an empty array
--- config
    location /t {
        form_input_max_body_size 10;
        set_form_input_multi $tags tag;
        set $s $form_input_status;
        array_join ',' $tags;
        echo "[$tags|$s]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
tag=a&tag=b&tag=c
--- response_body
[|too_large]
--- no_error_log
[error]



=== TEST 22: max_body_size: multipart
--- config
    location /t {
        form_input_multipart on;
        form_input_max_body_size 32;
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
. "--X--\r\n"
--- response_body
[|too_large]
--- no_error_log
[error]



=== TEST 23: max_body_size outranks a multipart content type without a boundary
--- config
    location /t {
        form_input_multipart on;
        form_input_max_body_size 8;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data
--- request
POST /t
0123456789
--- response_body
[|too_large]
--- no_error_log
[error]



=== TEST 24: max_body_size: a chunked body is measured once it is in
--- config
    location /t {
        form_input_max_body_size 10;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- raw_request eval
"POST /t HTTP/1.1\r
Host: localhost\r
Connection: close\r
Content-Type: application/x-www-form-urlencoded\r
Transfer-Encoding: chunked\r
\r
6\r
data=1\r
5\r
23456\r
0\r
\r
"
--- response_body
[|too_large]
--- error_log
request body of 11 bytes exceeds form_input_max_body_size



=== TEST 25: max_body_size: a chunked body within the limit
--- config
    location /t {
        form_input_max_body_size 10;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- raw_request eval
"POST /t HTTP/1.1\r
Host: localhost\r
Connection: close\r
Content-Type: application/x-www-form-urlencoded\r
Transfer-Encoding: chunked\r
\r
6\r
data=1\r
4\r
2345\r
0\r
\r
"
--- response_body
[12345|ok]
--- no_error_log
[error]



=== TEST 26: max_body_size: a body in a temporary file
--- config
    location /t {
        client_body_buffer_size 1k;
        form_input_max_body_size 2k;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request eval
"POST /t
data=" . ("a" x 4096)
--- response_body
[|too_large]
--- no_error_log
[error]



=== TEST 27: max_body_size: a body in a temporary file within the limit
--- config
    location /t {
        client_body_buffer_size 1k;
        form_input_max_body_size 8k;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request eval
"POST /t
pad=" . ("a" x 4096) . "&data=late"
--- response_body
[late|ok]
--- no_error_log
[error]



=== TEST 28: the limits are inherited from the http block
--- http_config
    form_input_max_fields 1;
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=1&b=2
--- response_body
[|too_many_fields]
--- no_error_log
[error]



=== TEST 29: and 0 switches one off again below
--- http_config
    form_input_max_fields 1;
    form_input_max_body_size 4;
    form_input_max_field_size 1;
--- config
    location /t {
        form_input_max_fields 0;
        form_input_max_body_size 0;
        form_input_max_field_size 0;
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=1234&b=2
--- response_body
[1234|ok]
--- no_error_log
[error]
