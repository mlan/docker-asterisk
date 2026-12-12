<?php
/*------------------------------------------------------------------------------
 itsp.php
 Mock ITSP SMS API used in test (7). Appends the fields of each POST request
 to /tmp/itsp.log and acknowledges it.
 Run with the PHP built-in web server:
 php -S 0.0.0.0:8080 itsp.php
*/
file_put_contents('/tmp/itsp.log', http_build_query($_POST) . "\n", FILE_APPEND);
echo "OK";
?>
