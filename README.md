# bash
Some random bash scripts

## ssh-wrapped
After a coworker posted something from Reddit about SSH wrapped, I created this script to get an overview of the SSH login attempts to my homelab. 

The base is awk and from there I went slightly overboard with the details I could pull from the logs. No IP lookup though (yet).

Example output:
``` 
============================================================
                     SSH WRAPPED
============================================================
  Total attempts   : 39112
  Your key logins  : 84 (0.21%)
  Unwanted knocks  : 39028
  Busiest day      : Dec 06 (2859 attempts)
  Peak hour        : 15:00 (2627 attempts)

--- Monthly Breakdown --------------------------------------
MONTH      ATTEMPTS     YOUR LOGINS  YOUR %
Dec        30591        66           0.22%
Nov        8521         18           0.21%

--- Top 10 Attacking IPs -----------------------------------
    1199  202.165.25.8
    1158  91.236.116.50
     748  164.30.7.153
     730  103.214.74.136
     691  212.116.232.52
     679  93.123.109.119
     584  193.47.62.152
     583  195.178.110.227
     580  103.214.74.137
     426  195.178.110.228

--- Top 10 Guessed Usernames -------------------------------
    4008  admin
    4002  ubuntu
    1720  user
    1391  debian
     348  administrator
     301  deploy
     266  developer
     243  dev
     235  claude
     214  ftpuser
============================================================
```