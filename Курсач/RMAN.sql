--sqlplus
shutdown immediate;
startup mount;
alter database archivelog;
alter database open;
exit

mkdir -p /opt/oracle/backup

rman;

connect target /

RUN {
  ALLOCATE CHANNEL c1 DEVICE TYPE DISK;

  BACKUP AS COMPRESSED BACKUPSET DATABASE
    FORMAT '/opt/oracle/backup/db_%U.bkp';

  BACKUP CURRENT CONTROLFILE
    FORMAT '/opt/oracle/backup/control_%U.bkp';

  BACKUP SPFILE
    FORMAT '/opt/oracle/backup/spfile_%U.bkp';

  BACKUP ARCHIVELOG ALL
    FORMAT '/opt/oracle/backup/arch_%U.bkp';

  RELEASE CHANNEL c1;
}

--delete on opt/oracle/oradata/ORCLCDB/.dbf
--sqlplus

shutdown abort;
startup;

--после этого показываем, что не работает

-- rman

rman;

connect target /

catalog start with '/opt/oracle/backup/';

restore database;
recover database;

alter database open;


