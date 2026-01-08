CREATE OR REPLACE TRIGGER TRG_Users_Balance_Check
BEFORE INSERT OR UPDATE OF Balance ON Users
FOR EACH ROW
BEGIN
    IF :NEW.Balance < 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Баланс пользователя не может быть отрицательным');
        RAISE_APPLICATION_ERROR(-20400, 'Баланс пользователя не может быть отрицательным');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER TRG_Users_Active_Check
BEFORE INSERT ON Reservations
FOR EACH ROW
DECLARE
    v_IsActive NUMBER;
BEGIN
    SELECT IsActive INTO v_IsActive
    FROM Users
    WHERE User_ID = :NEW.User_ID;
    
    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нельзя создать бронь для заблокированного пользователя');
        RAISE_APPLICATION_ERROR(-20401, 'Нельзя создать бронь для заблокированного пользователя');
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь не найден');
        RAISE_APPLICATION_ERROR(-20402, 'Пользователь не найден');
END;
/

CREATE OR REPLACE TRIGGER TRG_Users_DateBirth_Check
BEFORE INSERT OR UPDATE OF DateBirth ON Users
FOR EACH ROW
BEGIN
    IF :NEW.DateBirth > SYSDATE THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Дата рождения не может быть в будущем');
        RAISE_APPLICATION_ERROR(-20403, 'Дата рождения не может быть в будущем');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER TRG_Salesmans_Active_Check_TS
BEFORE INSERT ON TicketsSales
FOR EACH ROW
DECLARE
    v_IsActive NUMBER;
BEGIN
    IF :NEW.Salesman_ID IS NOT NULL THEN
        SELECT IsActive INTO v_IsActive
        FROM Salesmans
        WHERE Salesman_ID = :NEW.Salesman_ID;
        
        IF v_IsActive = 0 THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нельзя продать билет через заблокированного продавца');
            RAISE_APPLICATION_ERROR(-20410, 'Нельзя продать билет через заблокированного продавца');
        END IF;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец не найден');
        RAISE_APPLICATION_ERROR(-20411, 'Продавец не найден');
END;
/

CREATE OR REPLACE TRIGGER TRG_Salesmans_Active_Check_ASA
BEFORE INSERT ON AttractionsSalesmans
FOR EACH ROW
DECLARE
    v_IsActive NUMBER;
BEGIN
    IF :NEW.Salesman_ID IS NOT NULL THEN
        SELECT IsActive INTO v_IsActive
        FROM Salesmans
        WHERE Salesman_ID = :NEW.Salesman_ID;
        
        IF v_IsActive = 0 THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нельзя назначить заблокированного продавца на аттракцион');
            RAISE_APPLICATION_ERROR(-20412, 'Нельзя назначить заблокированного продавца на аттракцион');
        END IF;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец не найден');
        RAISE_APPLICATION_ERROR(-20413, 'Продавец не найден');
END;
/

CREATE OR REPLACE TRIGGER TRG_Reservations_Date_Check
BEFORE INSERT OR UPDATE OF DateReservation ON Reservations
FOR EACH ROW
BEGIN
    IF :NEW.DateReservation < TRUNC(SYSDATE) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нельзя создать бронь на прошлую дату');
        RAISE_APPLICATION_ERROR(-20420, 'Нельзя создать бронь на прошлую дату');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_attractions_popularity_update
AFTER INSERT OR DELETE ON TicketsSales
DECLARE
BEGIN
    UPDATE Attractions a
    SET PopularityScore = (
        SELECT COUNT(ts.TicketSales_ID)
        FROM Reservations r
        JOIN TicketsSales ts ON r.Reservation_ID = ts.Reservation_ID
        WHERE r.Attraction_ID = a.Attraction_ID
    )
    WHERE a.Attraction_ID IN (
        SELECT DISTINCT r.Attraction_ID
        FROM Reservations r
        JOIN TicketsSales ts ON r.Reservation_ID = ts.Reservation_ID
    );
END;
/

