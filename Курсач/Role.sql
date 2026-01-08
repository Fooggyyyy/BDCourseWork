CREATE ROLE user_role;
CREATE ROLE salesman_role;
CREATE ROLE admin_role;

GRANT CREATE SESSION TO user_role;

GRANT SELECT, INSERT, UPDATE ON Users TO user_role;
GRANT SELECT ON Attractions TO user_role;
GRANT SELECT ON AttractionsCategory TO user_role;
GRANT SELECT ON Tickets TO user_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON Reservations TO user_role;
GRANT SELECT ON TicketsSales TO user_role;

GRANT CREATE SESSION TO salesman_role;

GRANT SELECT ON Users TO salesman_role;
GRANT SELECT ON Attractions TO salesman_role;
GRANT SELECT ON AttractionsCategory TO salesman_role;
GRANT SELECT ON Tickets TO salesman_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON TicketsSales TO salesman_role;
GRANT SELECT ON Reservations TO salesman_role;
GRANT SELECT ON Salesmans TO salesman_role;
GRANT SELECT ON AttractionsSalesmans TO salesman_role;
GRANT SELECT ON AnalyticsSalesman TO salesman_role;
GRANT SELECT ON Filters TO salesman_role;

GRANT CREATE SESSION TO admin_role;

GRANT SELECT, INSERT, UPDATE, DELETE ON Users TO admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON Salesmans TO admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON Attractions TO admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON AttractionsCategory TO admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON Tickets TO admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON Reservations TO admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON TicketsSales TO admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON AttractionsSalesmans TO admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON Filters TO admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON AnalyticsSalesman TO admin_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON AnalyticsAdmin TO admin_role;

--mkdir -p /opt/oracle/oradata/json
--chmod 777 /opt/oracle/oradata/json
CREATE OR REPLACE DIRECTORY JSON_DIR AS '/opt/oracle/oradata/json';
GRANT READ, WRITE ON DIRECTORY JSON_DIR TO admin_role;

GRANT CREATE PROCEDURE TO admin_role;
GRANT CREATE TRIGGER TO admin_role;
GRANT CREATE VIEW TO admin_role;

CREATE PROFILE user_profile LIMIT
    PASSWORD_LIFE_TIME 180
    SESSIONS_PER_USER 5
    FAILED_LOGIN_ATTEMPTS 3
    PASSWORD_LOCK_TIME 1
    PASSWORD_REUSE_TIME 10
    PASSWORD_GRACE_TIME DEFAULT
    CONNECT_TIME 120
    IDLE_TIME 30;

CREATE PROFILE salesman_profile LIMIT
    PASSWORD_LIFE_TIME 180
    SESSIONS_PER_USER 10
    FAILED_LOGIN_ATTEMPTS 3
    PASSWORD_LOCK_TIME 1
    PASSWORD_REUSE_TIME 10
    PASSWORD_GRACE_TIME DEFAULT
    CONNECT_TIME 180
    IDLE_TIME 30;

CREATE PROFILE admin_profile LIMIT
    PASSWORD_LIFE_TIME 180
    SESSIONS_PER_USER 10
    FAILED_LOGIN_ATTEMPTS 3
    PASSWORD_LOCK_TIME 1
    PASSWORD_REUSE_TIME 10
    PASSWORD_GRACE_TIME DEFAULT
    CONNECT_TIME 180
    IDLE_TIME 30;

CREATE USER user1 IDENTIFIED BY user1
DEFAULT TABLESPACE REFERENCE_TS
TEMPORARY TABLESPACE TEMP
PROFILE user_profile;

GRANT user_role TO user1;
ALTER USER user1 QUOTA UNLIMITED ON REFERENCE_TS;
ALTER USER user1 QUOTA UNLIMITED ON TXN_TS;

CREATE USER salesman1 IDENTIFIED BY salesman1
DEFAULT TABLESPACE REFERENCE_TS
TEMPORARY TABLESPACE TEMP
PROFILE salesman_profile;

GRANT salesman_role TO salesman1;
ALTER USER salesman1 QUOTA UNLIMITED ON REFERENCE_TS;
ALTER USER salesman1 QUOTA UNLIMITED ON TXN_TS;
ALTER USER salesman1 QUOTA UNLIMITED ON ANALYTICS_TS;

CREATE USER admin1 IDENTIFIED BY admin1
DEFAULT TABLESPACE REFERENCE_TS
TEMPORARY TABLESPACE TEMP
PROFILE admin_profile;

GRANT admin_role TO admin1;
ALTER USER admin1 QUOTA UNLIMITED ON REFERENCE_TS;
ALTER USER admin1 QUOTA UNLIMITED ON TXN_TS;
ALTER USER admin1 QUOTA UNLIMITED ON ANALYTICS_TS;

GRANT CREATE ANY TABLE TO admin1;
GRANT DROP ANY TABLE TO admin1;
GRANT ALTER ANY TABLE TO admin1;
GRANT SELECT ANY TABLE TO admin1;
GRANT INSERT ANY TABLE TO admin1;
GRANT UPDATE ANY TABLE TO admin1;
GRANT DELETE ANY TABLE TO admin1;

COMMIT;

GRANT EXECUTE ON CreateReservation TO user_role;
GRANT EXECUTE ON CancelReservation TO user_role;
GRANT EXECUTE ON UpdateReservation TO user_role;
GRANT EXECUTE ON ViewMyReservations TO user_role;
GRANT EXECUTE ON FilterAttractions TO user_role;
GRANT EXECUTE ON TopUpBalance TO user_role;
GRANT EXECUTE ON ViewAllAttractions TO user_role;
GRANT EXECUTE ON AddUser TO user_role;
GRANT EXECUTE ON UpdateUserusers TO user_role;


GRANT EXECUTE ON SellTicket TO salesman_role;
GRANT EXECUTE ON CancelTicketSale TO salesman_role;
GRANT EXECUTE ON UpdateTicketSale TO salesman_role;
GRANT EXECUTE ON ViewAssignedAttractions TO salesman_role;
GRANT EXECUTE ON ViewMySales TO salesman_role;
GRANT EXECUTE ON ViewReservationsByAttractions TO salesman_role;
GRANT EXECUTE ON GenerateSalesmanAnalytics TO salesman_role;

GRANT EXECUTE ON AddUser TO admin_role; 
GRANT EXECUTE ON GetUsers TO admin_role; 
GRANT EXECUTE ON UpdateUser TO admin_role; 
GRANT EXECUTE ON DeleteUser TO admin_role; 
GRANT EXECUTE ON BlockUser TO admin_role; 
GRANT EXECUTE ON UnblockUser TO admin_role; 
GRANT EXECUTE ON AddSalesman TO admin_role; 
GRANT EXECUTE ON GetSalesmans TO admin_role; 
GRANT EXECUTE ON UpdateSalesman TO admin_role; 
GRANT EXECUTE ON DeleteSalesman TO admin_role; 
GRANT EXECUTE ON BlockSalesman TO admin_role; 
GRANT EXECUTE ON UnblockSalesman TO admin_role; 
GRANT EXECUTE ON AddAttractions TO admin_role; 
GRANT EXECUTE ON GetAttractions TO admin_role; 
GRANT EXECUTE ON UpdateAttractions TO admin_role; 
GRANT EXECUTE ON DeleteAttractions TO admin_role; 
GRANT EXECUTE ON AddTickets TO admin_role; 
GRANT EXECUTE ON GetTickets TO admin_role; 
GRANT EXECUTE ON UpdateTickets TO admin_role; 
GRANT EXECUTE ON DeleteTickets TO admin_role; 
GRANT EXECUTE ON AddReservations TO admin_role; 
GRANT EXECUTE ON GetReservations TO admin_role; 
GRANT EXECUTE ON UpdateReservations TO admin_role; 
GRANT EXECUTE ON DeleteReservations TO admin_role; 
GRANT EXECUTE ON AddFilters TO admin_role; 
GRANT EXECUTE ON GetFilters TO admin_role; 
GRANT EXECUTE ON UpdateFilters TO admin_role; 
GRANT EXECUTE ON DeleteFilters TO admin_role; 
GRANT EXECUTE ON AddAttractionsCategory TO admin_role; 
GRANT EXECUTE ON GetAttractionsCategory TO admin_role; 
GRANT EXECUTE ON UpdateAttractionsCategory TO admin_role; 
GRANT EXECUTE ON DeleteAttractionsCategory TO admin_role; 
GRANT EXECUTE ON AddAttractionsSalesmans TO admin_role; 
GRANT EXECUTE ON GetAttractionsSalesmans TO admin_role; 
GRANT EXECUTE ON UpdateAttractionsSalesmans TO admin_role; 
GRANT EXECUTE ON DeleteAttractionsSalesmans TO admin_role; 
GRANT EXECUTE ON GetTicketsSales TO admin_role; 
GRANT EXECUTE ON AddAnalyticsSalesman TO admin_role; 
GRANT EXECUTE ON GetAnalyticsSalesman TO admin_role; 
GRANT EXECUTE ON UpdateAnalyticsSalesman TO admin_role; 
GRANT EXECUTE ON DeleteAnalyticsSalesman TO admin_role; 
GRANT EXECUTE ON AddAnalyticsAdmin TO admin_role; 
GRANT EXECUTE ON GetAnalyticsAdmin TO admin_role; 
GRANT EXECUTE ON UpdateAnalyticsAdmin TO admin_role; 
GRANT EXECUTE ON DeleteAnalyticsAdmin TO admin_role;
GRANT EXECUTE ON FilterUsers TO admin_role;
GRANT EXECUTE ON FilterSalesmans TO admin_role;
GRANT EXECUTE ON GenerateAdminAnalytics TO admin_role;
GRANT EXECUTE ON ExportAnalyticsAdminJSON TO admin_role;
GRANT EXECUTE ON import_attractions_json TO admin_role;
GRANT EXECUTE ON PROC_SearchUsers TO admin_role;
GRANT EXECUTE ON PROC_SearchSalesmans TO admin_role;
GRANT EXECUTE ON PROC_SearchAttractions TO admin_role;
GRANT EXECUTE ON PROC_FilterAttractions_DBMS TO admin_role;
GRANT EXECUTE ON InsertLargeAttractionsSimple TO admin_role;
COMMIT;