<?php
/*------------------------------------------------------------------------------
 smtp.php
 Mock SMTP server used in test (9). Accepts every message, appends it to
 /tmp/smtp.log and acknowledges every command.
 Run with the PHP command line interpreter:
 php smtp.php
*/
$srv = stream_socket_server('tcp://0.0.0.0:2525', $errno, $errstr);
while ($c = stream_socket_accept($srv, -1)) {
	fwrite($c, "220 mock ESMTP\r\n");
	$data = false;
	while (($line = fgets($c)) !== false) {
		if ($data) {
			if (rtrim($line, "\r\n") === '.') {
				$data = false;
				fwrite($c, "250 OK\r\n");
			} else {
				file_put_contents('/tmp/smtp.log', $line, FILE_APPEND);
			}
			continue;
		}
		switch (strtoupper(substr($line, 0, 4))) {
		case 'DATA':
			$data = true;
			fwrite($c, "354 Go ahead\r\n");
			break;
		case 'QUIT':
			fwrite($c, "221 Bye\r\n");
			break 2;
		default:
			fwrite($c, "250 OK\r\n");
		}
	}
	fclose($c);
}
?>
