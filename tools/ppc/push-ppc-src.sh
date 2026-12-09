#!/bin/bash
# Sync changed files from /tmp/oxtl7-ppc-src to the guest tree ~/oxtl7-ppc
cd /tmp/oxtl7-ppc-src || exit 1
CHANGED=$(find . -newer /tmp/oxtl7-ppc-src.tar.gz -type f ! -path "./.git*" | sort)
[ -n "$1" ] && CHANGED="$@"
[ -z "$CHANGED" ] && { echo "nothing changed"; exit 0; }
for f in $CHANGED; do
  f=${f#./}
  mkdir -p /tmp/ppc-push/"$(dirname "$f")"
  cp "$f" /tmp/ppc-push/"$f"
  echo "push: $f"
done
cd /tmp/ppc-push && tar -czf /tmp/ppc-push.tgz . && scp -O -P 2222 -i /home/user/.ssh/tiger_key \
  -oStrictHostKeyChecking=no -oUserKnownHostsFile=/dev/null \
  -oKexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
  -oHostKeyAlgorithms=+ssh-rsa,ssh-dss -oPubkeyAcceptedAlgorithms=+ssh-rsa,ssh-dss \
  -oCiphers=+aes128-cbc,3des-cbc,aes128-ctr \
  /tmp/ppc-push.tgz user@localhost:~/ && ssh -p 2222 -i /home/user/.ssh/tiger_key -oBatchMode=yes \
  -oStrictHostKeyChecking=no -oUserKnownHostsFile=/dev/null \
  -oKexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
  -oHostKeyAlgorithms=+ssh-rsa,ssh-dss -oPubkeyAcceptedAlgorithms=+ssh-rsa,ssh-dss \
  -oCiphers=+aes128-cbc,3des-cbc,aes128-ctr \
  user@localhost 'cd ~/oxtl7-ppc && tar -xzf ~/ppc-push.tgz && rm ~/ppc-push.tgz && echo PUSHED'
rm -rf /tmp/ppc-push
