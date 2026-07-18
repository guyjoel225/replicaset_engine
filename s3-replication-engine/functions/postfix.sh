#!/bin/bash


##############################################
# POSTFIX MAIL ENGINE
##############################################


send_notification()
{


if [ "$ENABLE_MAIL" != "true" ]

then

return

fi



SUBJECT="[S3 REPLICATION] $STATUS - $REPLICATION_ID"



REPORT="$REPORT_DIR/${REPLICATION_ID}.html"



BODY=$(cat <<EOF

S3 Replication Manager


Status:
$STATUS


Replication ID:
$REPLICATION_ID


Source:
$SOURCE


Destination:
$DESTINATION


Transferred:
$TRANSFERRED


Speed:
$SPEED


Errors:
$ERRORS


Host:
$(hostname)


EOF
)



MAIL_FILE="/tmp/mail_${REPLICATION_ID}.txt"



{

echo "From: $MAIL_FROM"

echo "To: $MAIL_TO"

echo "Subject: $SUBJECT"

echo "Content-Type: text/html"

echo


echo "<html>"

echo "<body>"

echo "<h2>S3 Replication Report</h2>"

echo "<pre>"

echo "$BODY"

echo "</pre>"

echo "</body>"

echo "</html>"



} > "$MAIL_FILE"




if [ "$MAIL_ATTACH_REPORT" = "true" ]

then


{

cat "$MAIL_FILE"

echo

echo "--"

echo "Report file: $REPORT"


} | postfix sendmail "$MAIL_TO"


else


postfix sendmail "$MAIL_TO" < "$MAIL_FILE"


fi



rm -f "$MAIL_FILE"



log_success "Notification sent using Postfix"


}