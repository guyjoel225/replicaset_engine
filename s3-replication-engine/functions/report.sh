#!/bin/bash


##############################################
# HTML REPORT ENGINE
##############################################



generate_html_report()
{


REPORT_FILE="${REPORT_DIR}/${REPLICATION_ID}.html"



COLOR="green"


if [ "$STATUS" = "FAILED" ]
then

COLOR="red"

fi



if [ "$STATUS" = "WARNING" ]
then

COLOR="orange"

fi



cat > "$REPORT_FILE" <<EOF

<!DOCTYPE html>

<html>

<head>

<title>$REPORT_TITLE</title>


<style>

body {

font-family: Arial;
background:#f4f6f8;
padding:30px;

}


.card {

background:white;
border-radius:10px;
padding:20px;
margin-bottom:20px;

box-shadow:0 2px 5px #ccc;

}


.status {

font-size:24px;
font-weight:bold;
color:$COLOR;

}


table {

width:100%;
border-collapse:collapse;

}


td {

padding:10px;
border-bottom:1px solid #ddd;

}

</style>


</head>



<body>



<div class="card">

<h1>
S3 Replication Manager
</h1>


<div class="status">

$STATUS

</div>


</div>



<div class="card">


<h2>Replication</h2>


<table>

<tr>
<td>ID</td>
<td>$REPLICATION_ID</td>
</tr>


<tr>
<td>Host</td>
<td>$(hostname)</td>
</tr>


<tr>
<td>Source</td>
<td>$SOURCE</td>
</tr>


<tr>
<td>Destination</td>
<td>$DESTINATION</td>
</tr>


</table>


</div>




<div class="card">


<h2>Statistics</h2>


<table>


<tr>
<td>Transferred</td>
<td>$TRANSFERRED</td>
</tr>


<tr>
<td>Bytes</td>
<td>$BYTES</td>
</tr>


<tr>
<td>Speed</td>
<td>$SPEED</td>
</tr>


<tr>
<td>Errors</td>
<td>$ERRORS</td>
</tr>



</table>


</div>


</body>

</html>

EOF



log_success "HTML report generated"

}