#!/bin/bash
ssh -i /home/user/.ssh/tiger_key -p 2222 \
  -o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa \
  -o KexAlgorithms=+diffie-hellman-group-exchange-sha1,diffie-hellman-group1-sha1 \
  -o Ciphers=+aes128-cbc,3des-cbc,aes128-ctr \
  -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  user@localhost "$@"
