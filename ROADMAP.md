# Road map

## PrivateDial

- Make IVR customizable

## MiniVM

The application [MinivmGreet()](https://wiki.asterisk.org/wiki/display/AST/Asterisk+16+Application_MinivmGreet) is broken. Currently it only plays the "temp" message.
The bug is filed as [asterisk/asterisk#2395](https://github.com/asterisk/asterisk/issues/2395): MinivmGreet() never plays the busy or unavailable greeting, or the default message.

## Upgrade utility

- Shell utility that helps upgrading config files.

## Music on hold

- Script that converts sound files to wav 8000 Hz mono.

## AutoBan

- Currently the `.nft` file is loaded at container startup (entry.d) irrespective of whether autoband is enabled or not. Only load `.nft` files if autoband is enabled.
- Add option to get reverse DNS using gethostbyaddr($ip) in `show who`.
- Perhaps replace entry.d/ with /etc/conf.d/nftables?
- Allow intervals, e.g., 192.168.1.1-192.168.1.200, in blacklist and whitelist.

## WebSMS

## Asterisk modules
