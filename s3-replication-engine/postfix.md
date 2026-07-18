2. Installation Postfix
Ubuntu / Debian
apt update

apt install postfix mailutils

Pendant l'installation :

Choisir :

Internet with smarthost

ou :

Satellite system
3. Configuration Postfix

Fichier :

/etc/postfix/main.cf

Exemple entreprise :

myhostname = replication01.company.local


myorigin = company.local


relayhost = [smtp.company.local]:587


smtp_use_tls = yes


smtp_tls_security_level = encrypt


smtp_tls_CAfile = /etc/ssl/certs/ca-certificates.crt


inet_interfaces = loopback-only
4. Authentification SMTP

Si le serveur SMTP demande un compte :

Créer :

nano /etc/postfix/sasl_passwd

Contenu :

[smtp.company.local]:587 username:password

Sécuriser :

chmod 600 /etc/postfix/sasl_passwd

Créer la table :

postmap /etc/postfix/sasl_passwd

Puis :

systemctl restart postfix
5