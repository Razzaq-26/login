--Step 1: Find the orphaned SQL users (run in the affected database)
    USE YourDatabase;
    GO
    SELECT dp.name AS OrphanUser, dp.sid
    FROM sys.database_principals dp
    LEFT JOIN sys.server_principals sp ON dp.sid = sp.sid
    WHERE sp.sid IS NULL
      AND dp.type = 'S'
      AND dp.authentication_type_desc = 'INSTANCE'
      AND dp.principal_id > 4
      AND dp.name NOT IN ('guest');


-- 2: Skip the procedures (if store procedure not exits)

--Run this on (source). It generates the CREATE LOGIN commands for SQL logins, with the same SID and password hash:
--sql

    SELECT 'CREATE LOGIN [' + name + '] WITH PASSWORD = ' + CONVERT(varchar(max), password_hash, 1)
         + ' HASHED, SID = ' + CONVERT(varchar(max), sid, 1)
         + ', DEFAULT_DATABASE = [' + default_database_name + ']'
         + ', CHECK_POLICY = ' + CASE WHEN is_policy_checked = 1 THEN 'ON' ELSE 'OFF' END
         + ', CHECK_EXPIRATION = ' + CASE WHEN is_expiration_checked = 1 THEN 'ON' ELSE 'OFF' END + ';' AS CreateCmd
    FROM sys.sql_logins
    WHERE name NOT LIKE '##%' AND name <> 'sa';

    --Copy the output rows.
    --Run them on SERVERTWO (destination).
    --To do only the orphan logins, add AND name IN ('Login1','Login2').
    --Windows logins: run CREATE LOGIN [DOMAIN\User] FROM WINDOWS; on SERVERTWO. No SID needed.


--3.check list


            SELECT name FROM master.sys.procedures WHERE name IN ('sp_help_revlogin','sp_hexadecimal');
            EXEC master.dbo.sp_help_revlogin;                  -- all logins
            EXEC master.dbo.sp_help_revlogin 'LoginName';      -- one login


--4. cross check throughliked server

    SELECT a.name,
           a.sid AS SID_ServerOne,
           b.sid AS SID_ServerTwo
    FROM sys.server_principals a
    JOIN [SERVERTWO].master.sys.server_principals b
      ON a.name = b.name
     AND a.sid = b.sid
    WHERE a.type IN ('S','U','G')
      AND a.name NOT LIKE '##%'
      AND a.name NOT LIKE 'NT %';

