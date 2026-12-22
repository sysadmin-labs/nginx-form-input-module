# vi:set ft= ts=4 sw=4 et fdm=marker:

# A field sent more than once has to come out the same way whichever
# encoding carried it: set_form_input takes the first occurrence,
# set_form_input_multi takes all of them in the order they were sent,
# empty ones included, and names match without regard to case.  Every
# case here is run once urlencoded and once as multipart.

use lib 'lib';
use Test::Nginx::Socket;

plan tests => repeat_each() * 3 * blocks();

no_long_string();

run_tests();

__DATA__

=== TEST 1: urlencoded: the first occurrence wins
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=first&data=second
--- response_body
[first|ok]
--- no_error_log
[error]



=== TEST 2: multipart: the first occurrence wins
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
. "first\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"data\"\r\n"
. "\r\n"
. "second\r\n"
. "--X--\r\n"
--- response_body
[first|ok]
--- no_error_log
[error]



=== TEST 3: urlencoded: an empty first occurrence still wins
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
data=&data=second
--- response_body
[|empty]
--- no_error_log
[error]



=== TEST 4: multipart: an empty first occurrence still wins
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
. "\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"data\"\r\n"
. "\r\n"
. "second\r\n"
. "--X--\r\n"
--- response_body
[|empty]
--- no_error_log
[error]



=== TEST 5: urlencoded: the first spelling wins, whatever its case
--- config
    location /t {
        set_form_input $data;
        echo "[$data|$form_input_status]";
    }
--- more_headers
Content-Type: application/x-www-form-urlencoded
--- request
POST /t
DATA=upper&data=lower
--- response_body
[upper|ok]
--- no_error_log
[error]



=== TEST 6: multipart: the first spelling wins, whatever its case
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
. "Content-Disposition: form-data; name=\"DATA\"\r\n"
. "\r\n"
. "upper\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"data\"\r\n"
. "\r\n"
. "lower\r\n"
. "--X--\r\n"
--- response_body
[upper|ok]
--- no_error_log
[error]



=== TEST 7: urlencoded: multi keeps every occurrence in order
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
tag=c&other=x&TAG=a&tag=&tag=b
--- response_body
[c,a,,b|ok]
--- no_error_log
[error]



=== TEST 8: multipart: multi keeps every occurrence in order
--- config
    location /t {
        form_input_multipart on;
        set_form_input_multi $tags tag;
        set $s $form_input_status;
        array_join ',' $tags;
        echo "[$tags|$s]";
    }
--- more_headers
Content-Type: multipart/form-data; boundary=X
--- request eval
"POST /t\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"tag\"\r\n"
. "\r\n"
. "c\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"other\"\r\n"
. "\r\n"
. "x\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"TAG\"\r\n"
. "\r\n"
. "a\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"tag\"\r\n"
. "\r\n"
. "\r\n"
. "--X\r\n"
. "Content-Disposition: form-data; name=\"tag\"\r\n"
. "\r\n"
. "b\r\n"
. "--X--\r\n"
--- response_body
[c,a,,b|ok]
--- no_error_log
[error]
