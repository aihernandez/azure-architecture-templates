-- Planned data-plane step. Execute as the Entra administrator in appdata,
-- from a host with private network access, only after explicit authorization.
-- Replace the NULL with the reviewed App Service managed identity client ID.
-- Do not grant db_owner or enable public SQL access to run this script.
SET XACT_ABORT ON;
DECLARE @ClientId uniqueidentifier = NULL;
IF @ClientId IS NULL
    THROW 50000, 'Set the reviewed managed identity client ID before execution.', 1;

DECLARE @Sid varbinary(16) = CONVERT(varbinary(16), @ClientId);
DECLARE @ExistingSid varbinary(85) =
    (SELECT sid FROM sys.database_principals WHERE name = N'app-runtime');
IF @ExistingSid IS NOT NULL AND @ExistingSid <> @Sid
    THROW 50001, 'app-runtime belongs to a different principal; review before changing.', 1;

BEGIN TRANSACTION;
IF @ExistingSid IS NULL
BEGIN
    DECLARE @CreateUser nvarchar(max) =
        N'CREATE USER [app-runtime] WITH SID = '
        + CONVERT(varchar(34), @Sid, 1) + N', TYPE = E;';
    EXEC sys.sp_executesql @CreateUser;
END;
IF SCHEMA_ID(N'app') IS NULL
    EXEC(N'CREATE SCHEMA [app] AUTHORIZATION [dbo];');
IF DATABASE_PRINCIPAL_ID(N'app-executor') IS NULL
    CREATE ROLE [app-executor] AUTHORIZATION [dbo];
GRANT EXECUTE ON SCHEMA::[app] TO [app-executor];
IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members
    WHERE role_principal_id = DATABASE_PRINCIPAL_ID(N'app-executor')
      AND member_principal_id = DATABASE_PRINCIPAL_ID(N'app-runtime')
)
    ALTER ROLE [app-executor] ADD MEMBER [app-runtime];
COMMIT;

-- This reference grants execution only in schema app. Actual application stored
-- procedures and any additional permissions require a separate reviewed migration.
