Hier ist eine simple, kontrollierbare Lösung Microsoft Edge für Server upzudaten, die keinen Internetzugriff haben oder in einer DMZ stehen.

Die Lösung beinhaltet ein Powershell-Skript, eine Versions-Datei und die MSI von Edge selbst. 

Es wird ein freigegebener/zentraler Ordner benötigt, auf dem die Edge MSI abgelegt wird. 
Die Version-txt beinhaltet die aktuell gewünschte Version. 
Das Powershell-Skript prüft die aktuell installierte Version. Ist kein Edge installiert, Abbruch. 
Ist Edge in der gewünschten Version vorhanden, Abbruch; Nicht in gewünschter Version vorhanden, Update.

Zur Prüfung des Vorgangs wird ein Log unter C:\ProgramData\EdgeUpdate geschrieben.




Here's a simple, controllable solution for updating Microsoft Edge on servers that don't have internet access or are located in a DMZ.

The solution includes a PowerShell script, a version file, and the Edge MSI itself.

A shared/central folder is required to place the Edge MSI.

The version file contains the desired version.

The PowerShell script checks the currently installed version. If no Edge is installed, it aborts.

If the desired version of Edge is present, it aborts; if not, it updates.

A log file is written to C:\ProgramData\EdgeUpdate to monitor the process.
