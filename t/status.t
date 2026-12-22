# vi:set ft= ts=4 sw=4 et fdm=marker:

# $form_input_status tells apart what an empty variable alone cannot: a
# field that is not there, one that was sent empty, a body the module
# never looked at, and a body that does not parse.

use lib 'lib';
use Test::Nginx::Socket;

plan tests => repeat_each() * 3 * blocks();

no_long_string();

run_tests();

__DATA__

=== TEST 1: a field with a value
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=value&x=1
--- response_body
[value|ok]
--- no_error_log
[error]



=== TEST 2: a field sent empty
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
x=1&data=&y=2
--- response_body
[|empty]
--- no_error_log
[error]



=== TEST 3: a field that is not there
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
x=1&y=2
--- response_body
[|missing]
--- no_error_log
[error]



=== TEST 4: a name without an equals sign is not a field with a value
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data&x=1
--- response_body
[|missing]
--- no_error_log
[error]



=== TEST 5: an empty body
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
--- response_body
[|missing]
--- no_error_log
[error]



=== TEST 6: a GET is not looked at
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- request
GET /t
--- response_body
[|none]
--- no_error_log
[error]



=== TEST 7: neither is a body of another type
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: text/plain
--- request
POST /t
data=value
--- response_body
[|none]
--- no_error_log
[error]



=== TEST 8: nor a multipart body without the switch
--- config
    location /t {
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
[|none]
--- no_error_log
[error]



=== TEST 9: the variable outside a location that reads a form
--- config
    location /t {
        echo "[$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=value
--- response_body
[none]
--- no_error_log
[error]



=== TEST 10: a broken percent escape elsewhere still hands the value out
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=value&x=%zz
--- response_body
[value|bad_encoding]
--- no_error_log
[error]



=== TEST 11: a percent escape cut off by the end of the body
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=a%4
--- response_body
[a%4|bad_encoding]
--- no_error_log
[error]



=== TEST 12: well formed escapes in both cases are fine
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=%2F%2f%41&x=%00%ff
--- response_body
[%2F%2f%41|ok]
--- no_error_log
[error]



=== TEST 13: each directive leaves its own status behind
--- config
    location /t {
        set_form_input $one;
        set $one_status $form_input_status;
        set_form_input $two;
        set $two_status $form_input_status;
        set_form_input $three;
        echo "[$one_status|$two_status|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
one=1&two=
--- response_body
[ok|empty|missing]
--- no_error_log
[error]



=== TEST 14: multi: ok as soon as one occurrence carries a value
--- config
    location /t {
        set_form_input_multi $tags tag;
        set $s $form_input_status;
        array_join ',' $tags;
        echo "[$tags|$s]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
tag=&tag=b
--- response_body
[,b|ok]
--- no_error_log
[error]



=== TEST 15: multi: empty when every occurrence is
--- config
    location /t {
        set_form_input_multi $tags tag;
        set $s $form_input_status;
        array_join ',' $tags;
        echo "[$tags|$s]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
tag=&tag=
--- response_body
[,|empty]
--- no_error_log
[error]



=== TEST 16: multi: missing, and none for a GET
--- config
    location /t {
        set_form_input_multi $tags tag;
        set $s $form_input_status;
        array_join ',' $tags;
        echo "[$tags|$s]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
other=1
--- response_body
[|missing]
--- no_error_log
[error]



=== TEST 17: multi on a GET
--- config
    location /t {
        set_form_input_multi $tags tag;
        set $s $form_input_status;
        array_join ',' $tags;
        echo "[$tags|$s]";
    }
--- request
GET /t
--- response_body
[|none]
--- no_error_log
[error]



=== TEST 18: a body in a temporary file
--- config
    location /t {
        client_body_buffer_size 1k;
        set_form_input $data;
        set $s $form_input_status;
        set_form_input $gone;
        echo "[$data|$s|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request eval
"POST /t
pad=" . ("a" x 4096) . "&data=late"
--- response_body
[late|ok|missing]
--- no_error_log
[error]



=== TEST 19: multipart: ok, empty and missing
--- config
    location /t {
        form_input_multipart on;

        set_form_input $one;
        set $one_status $form_input_status;
        set_form_input $two;
        set $two_status $form_input_status;
        set_form_input $three;
        echo "[$one|$one_status|$two_status|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request eval
"POST /t\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"one\"\r\n"
. "\r\n"
. "1\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"two\"\r\n"
. "\r\n"
. "\r\n"
. "--X--\r\n"
--- response_body
[1|ok|empty|missing]
--- no_error_log
[error]



=== TEST 20: multipart: a file part of the name is no field
--- config
    location /t {
        form_input_multipart on;

        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request eval
"POST /t\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"data\"; filename=\"a.txt\"\r\n"
. "\r\n"
. "file content\r\n"
. "--X--\r\n"
--- response_body
[|missing]
--- no_error_log
[error]



=== TEST 21: multipart: a body cut short keeps the field in front of the fault
--- config
    location /t {
        form_input_multipart on;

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
[value|bad_multipart]
--- error_log
the multipart body does not hold together



=== TEST 22: multipart: no boundary parameter
--- config
    location /t {
        form_input_multipart on;

        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data
--- request eval
"POST /t\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"data\"\r\n"
. "\r\n"
. "value\r\n"
. "--X--\r\n"
--- response_body
[|bad_multipart]
--- error_log
no usable boundary



=== TEST 23: multipart: a body without a single delimiter
--- config
    location /t {
        form_input_multipart on;

        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request
POST /t
data=value
--- response_body
[|bad_multipart]
--- error_log
the multipart body does not hold together



=== TEST 24: multipart: nothing but the closing delimiter
--- config
    location /t {
        form_input_multipart on;

        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request eval
"POST /t\n--X--\r\n"
--- response_body
[|missing]
--- no_error_log
[error]



=== TEST 25: multipart: the parts that are refused are not faults
--- config
    location /t {
        form_input_multipart on;

        set_form_input $data;
        set $s $form_input_status;
        set_form_input $next;
        echo "[$data|$s|$next|$form_input_status]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request eval
"POST /t\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"data\"\r\n"
. "Content-Transfer-Encoding: base64\r\n"
. "\r\n"
. "dmFsdWU=\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"next\"\r\n"
. "\r\n"
. "plain\r\n"
. "--X--\r\n"
--- response_body
[|missing|plain|ok]
--- no_error_log
[error]
