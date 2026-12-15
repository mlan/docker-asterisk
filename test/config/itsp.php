<?php
/*------------------------------------------------------------------------------
 itsp.php
 Mock ITSP SMS API used in tests (7) and (13). Appends the fields of each POST
 request to /tmp/itsp.log. Also writes the request URI, Authorization header
 and raw body of the last request to /tmp/itsp.uri, /tmp/itsp.auth and
 /tmp/itsp.body. Responds with the contents of /tmp/itsp.resp, if it exists,
 otherwise with "OK", and with the HTTP status in /tmp/itsp.code, if it exists.
 Run with the PHP built-in web server:
 php -S 0.0.0.0:8080 itsp.php
*/
$headers = getallheaders();
file_put_contents('/tmp/itsp.log', http_build_query($_POST) . "\n", FILE_APPEND);
file_put_contents('/tmp/itsp.uri', $_SERVER['REQUEST_URI']);
file_put_contents('/tmp/itsp.auth', $headers['Authorization'] ?? '');
file_put_contents('/tmp/itsp.body', file_get_contents('php://input'));
if (is_readable('/tmp/itsp.code'))
	http_response_code((int)file_get_contents('/tmp/itsp.code'));
echo is_readable('/tmp/itsp.resp') ? file_get_contents('/tmp/itsp.resp') : "OK";
?>
