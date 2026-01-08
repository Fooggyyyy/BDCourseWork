CREATE OR REPLACE PROCEDURE CreateReservation(
    p_User_ID IN NUMBER,
    p_Attraction_ID IN NUMBER,
    p_DateReservation IN DATE
) AS
    v_AgeLimit NUMBER;
    v_UserName NCHAR(50);
    v_UserAge NUMBER;
    v_UserDateBirth DATE;
    v_IsActive NUMBER;
    v_TicketCount NUMBER;
    e_UserBlocked EXCEPTION;
    e_InvalidDate EXCEPTION;
    e_InvalidDateBirth EXCEPTION;
    e_AgeLimit EXCEPTION;
    e_NoTickets EXCEPTION;
BEGIN
    BEGIN
        SELECT IsActive, DateBirth, FullName INTO v_IsActive, v_UserDateBirth, v_UserName
        FROM Users
        WHERE User_ID = p_User_ID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь не найден');
            RETURN;
        WHEN TOO_MANY_ROWS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей пользователя');
            RETURN;
    END;
    
    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь заблокирован');
        RETURN;
    END IF;
    
    IF p_DateReservation < TRUNC(SYSDATE) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нельзя создать бронь на прошлую дату');
        RETURN;
    END IF;
    
    BEGIN
        SELECT AgeLimit INTO v_AgeLimit
        FROM Attractions
        WHERE Attraction_ID = p_Attraction_ID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аттракцион не найден');
            RETURN;
        WHEN TOO_MANY_ROWS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей аттракциона');
            RETURN;
    END;
    
    v_UserAge := TRUNC(MONTHS_BETWEEN(SYSDATE, v_UserDateBirth) / 12);
    
    IF v_UserAge < v_AgeLimit THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь не достиг необходимого возраста для данного аттракциона');
        RETURN;
    END IF;
    
    BEGIN
        SELECT NVL(SUM(TotalCount), 0) INTO v_TicketCount
        FROM Tickets
        WHERE Attraction_ID = p_Attraction_ID;
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при проверке доступности билетов: ' || SQLERRM);
            RETURN;
    END;
    
    IF v_TicketCount = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нет доступных билетов для данного аттракциона');
        RETURN;
    END IF;
    
    BEGIN
        INSERT INTO Reservations (Attraction_ID, User_ID, DateReservation)
        VALUES (p_Attraction_ID, p_User_ID, p_DateReservation);
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нарушение уникальности данных при создании брони');
            RETURN;
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при вставке брони: ' || SQLERRM);
            RETURN;
    END;

COMMIT;

    
    COMMIT;
    
    DBMS_OUTPUT.PUT_LINE('Регистрация для пользователя ' || v_UserName || ' успешно создана ');
EXCEPTION
    WHEN e_UserBlocked THEN
        ROLLBACK;
        RETURN;
    WHEN e_InvalidDateBirth THEN
        ROLLBACK;
        RETURN;
    WHEN e_InvalidDate THEN
        ROLLBACK;
        RETURN;
    WHEN e_AgeLimit THEN
        ROLLBACK;
        RETURN;
    WHEN e_NoTickets THEN
        ROLLBACK;
        RETURN;
    WHEN VALUE_ERROR THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка преобразования типов данных: ' || SQLERRM);
        RETURN;
    WHEN INVALID_NUMBER THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Некорректное числовое значение: ' || SQLERRM);
        RETURN;
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при создании брони: ' || SQLERRM);
        RETURN;
END CreateReservation;
/


CREATE OR REPLACE PROCEDURE CancelReservation(
    p_Reservation_ID IN NUMBER,
    p_User_ID IN NUMBER
) AS
    v_Attraction_ID NUMBER;
    v_DateReservation DATE;
    v_ReservationUser_ID NUMBER;
    v_TicketSalesCount NUMBER;
    e_NotOwner EXCEPTION;
BEGIN
    BEGIN
        SELECT Attraction_ID, User_ID, DateReservation 
        INTO v_Attraction_ID, v_ReservationUser_ID, v_DateReservation
        FROM Reservations
        WHERE Reservation_ID = p_Reservation_ID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Бронь не найдена');
            RETURN;
        WHEN TOO_MANY_ROWS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей брони');
            RETURN;
    END;
    
    IF v_ReservationUser_ID != p_User_ID THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Вы можете отменять только свои брони');
        RETURN;
    END IF;
    
    BEGIN
        SELECT COUNT(*) INTO v_TicketSalesCount
        FROM TicketsSales
        WHERE Reservation_ID = p_Reservation_ID;
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при проверке продаж: ' || SQLERRM);
            RETURN;
    END;
    
    IF v_TicketSalesCount > 0 THEN
        BEGIN
            UPDATE Tickets t
            SET TotalCount = TotalCount + (
                SELECT COUNT(*) 
                FROM TicketsSales ts 
                WHERE ts.Ticket_ID = t.Ticket_ID 
                AND ts.Reservation_ID = p_Reservation_ID
            )
            WHERE Ticket_ID IN (
                SELECT Ticket_ID 
                FROM TicketsSales 
                WHERE Reservation_ID = p_Reservation_ID
            );
            
            DELETE FROM TicketsSales WHERE Reservation_ID = p_Reservation_ID;
        EXCEPTION
            WHEN OTHERS THEN
                DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при возврате билетов: ' || SQLERRM);
                RETURN;
        END;
    END IF;
    
    BEGIN
        DELETE FROM Reservations WHERE Reservation_ID = p_Reservation_ID;
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при удалении брони: ' || SQLERRM);
            RETURN;
    END;
    
    COMMIT;
    
    DBMS_OUTPUT.PUT_LINE('Регистрация успешно отменена на аттракцион с ID ' || v_Attraction_ID);
EXCEPTION
    WHEN e_NotOwner THEN
        ROLLBACK;
        RETURN;
    WHEN VALUE_ERROR THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка преобразования типов данных: ' || SQLERRM);
        RETURN;
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при отмене брони: ' || SQLERRM);
        RETURN;
END CancelReservation;
/

CREATE OR REPLACE PROCEDURE UpdateReservation(
    p_Reservation_ID IN NUMBER,
    p_User_ID IN NUMBER,
    p_NewDateReservation IN DATE DEFAULT NULL,
    p_NewAttraction_ID IN NUMBER DEFAULT NULL
) AS
    v_CurrentDate DATE;
    v_CurrentAttraction_ID NUMBER;
    v_ReservationUser_ID NUMBER;
    v_AgeLimit NUMBER;
    v_UserAge NUMBER;
    v_UserDateBirth DATE;
    v_IsActive NUMBER;
    e_NotOwner EXCEPTION;
    e_UserBlocked EXCEPTION;
    e_InvalidDate EXCEPTION;
    e_AgeLimit EXCEPTION;
BEGIN
    BEGIN
        SELECT DateReservation, Attraction_ID, User_ID 
        INTO v_CurrentDate, v_CurrentAttraction_ID, v_ReservationUser_ID
        FROM Reservations
        WHERE Reservation_ID = p_Reservation_ID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Бронь не найдена');
            RETURN;
        WHEN TOO_MANY_ROWS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей брони');
            RETURN;
    END;
    
    IF v_ReservationUser_ID != p_User_ID THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Вы можете изменять только свои брони');
        RETURN;
    END IF;
    
    BEGIN
        SELECT IsActive, DateBirth INTO v_IsActive, v_UserDateBirth
        FROM Users
        WHERE User_ID = p_User_ID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь не найден');
            RETURN;
        WHEN TOO_MANY_ROWS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей пользователя');
            RETURN;
    END;
    
    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь заблокирован');
        RETURN;
    END IF;
    
    IF p_NewDateReservation IS NOT NULL THEN
        IF p_NewDateReservation < TRUNC(SYSDATE) THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нельзя изменить бронь на прошлую дату');
            RETURN;
        END IF;
        BEGIN
            UPDATE Reservations 
            SET DateReservation = p_NewDateReservation
            WHERE Reservation_ID = p_Reservation_ID;
        EXCEPTION
            WHEN OTHERS THEN
                DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при обновлении даты брони: ' || SQLERRM);
                RETURN;
        END;
    END IF;
    
    IF p_NewAttraction_ID IS NOT NULL THEN
        BEGIN
            SELECT AgeLimit INTO v_AgeLimit
            FROM Attractions
            WHERE Attraction_ID = p_NewAttraction_ID;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аттракцион не найден');
                RETURN;
            WHEN TOO_MANY_ROWS THEN
                DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей аттракциона');
                RETURN;
        END;
        
        v_UserAge := TRUNC(MONTHS_BETWEEN(SYSDATE, v_UserDateBirth) / 12);
        
        IF v_UserAge < v_AgeLimit THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь не достиг необходимого возраста для данного аттракциона');
            RETURN;
        END IF;
        
        BEGIN
            UPDATE Reservations 
            SET Attraction_ID = p_NewAttraction_ID
            WHERE Reservation_ID = p_Reservation_ID;
        EXCEPTION
            WHEN OTHERS THEN
                DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при обновлении аттракциона: ' || SQLERRM);
                RETURN;
        END;
    END IF;
    
    DBMS_OUTPUT.PUT_LINE('Данные успешно обновлены для регистрации с ID ' || v_ReservationUser_ID);
    COMMIT;
    
EXCEPTION
    WHEN e_NotOwner THEN
        ROLLBACK;
        RETURN;
    WHEN e_UserBlocked THEN
        ROLLBACK;
        RETURN;
    WHEN e_InvalidDate THEN
        ROLLBACK;
        RETURN;
    WHEN e_AgeLimit THEN
        ROLLBACK;
        RETURN;
    WHEN VALUE_ERROR THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка преобразования типов данных: ' || SQLERRM);
        RETURN;
    WHEN INVALID_NUMBER THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Некорректное числовое значение: ' || SQLERRM);
        RETURN;
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при обновлении брони: ' || SQLERRM);
        RETURN;
END UpdateReservation;
/

CREATE OR REPLACE PROCEDURE ViewMyReservations(
    p_User_ID IN NUMBER
) AS
    v_IsActive NUMBER;

    v_Reservation_ID     Reservations.Reservation_ID%TYPE;
    v_DateReservation    Reservations.DateReservation%TYPE;
    v_NameAttraction     Attractions.NameAttraction%TYPE;
    v_AgeLimit           Attractions.AgeLimit%TYPE;
    v_FearLevel          Attractions.FearLevel%TYPE;
    v_NameCategory       AttractionsCategory.NameCategory%TYPE;
    v_TicketsCount       NUMBER;
    v_TotalPrice         NUMBER;

    e_UserBlocked EXCEPTION;

    CURSOR cur_Res IS
        SELECT 
            r.Reservation_ID,
            r.DateReservation,
            a.NameAttraction,
            a.AgeLimit,
            a.FearLevel,
            ac.NameCategory,
            (SELECT COUNT(*) 
             FROM TicketsSales ts 
             WHERE ts.Reservation_ID = r.Reservation_ID) AS TicketsCount,
            (SELECT SUM(t.Price) 
             FROM TicketsSales ts 
             JOIN Tickets t ON ts.Ticket_ID = t.Ticket_ID 
             WHERE ts.Reservation_ID = r.Reservation_ID) AS TotalPrice
        FROM Reservations r
        JOIN Attractions a ON r.Attraction_ID = a.Attraction_ID
        JOIN AttractionsCategory ac ON a.Category_ID = ac.Category_ID
        WHERE r.User_ID = p_User_ID
        ORDER BY r.DateReservation DESC;

BEGIN
    BEGIN
        SELECT IsActive INTO v_IsActive
        FROM Users
        WHERE User_ID = p_User_ID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь не найден');
            RETURN;
        WHEN TOO_MANY_ROWS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей пользователя');
            RETURN;
    END;

    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь заблокирован');
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('==== Список броней пользователя ' || p_User_ID || ' ====');

    OPEN cur_Res;
    LOOP
        FETCH cur_Res INTO 
            v_Reservation_ID,
            v_DateReservation,
            v_NameAttraction,
            v_AgeLimit,
            v_FearLevel,
            v_NameCategory,
            v_TicketsCount,
            v_TotalPrice;

        EXIT WHEN cur_Res%NOTFOUND;

        DBMS_OUTPUT.PUT_LINE('-----------------------------------------');
        DBMS_OUTPUT.PUT_LINE('Reservation ID: ' || v_Reservation_ID);
        DBMS_OUTPUT.PUT_LINE('Дата брони:     ' || v_DateReservation);
        DBMS_OUTPUT.PUT_LINE('Аттракцион:     ' || v_NameAttraction);
        DBMS_OUTPUT.PUT_LINE('Категория:      ' || v_NameCategory);
        DBMS_OUTPUT.PUT_LINE('Возрастной лимит: ' || v_AgeLimit);
        DBMS_OUTPUT.PUT_LINE('Уровень страха: ' || v_FearLevel);
        DBMS_OUTPUT.PUT_LINE('Кол-во билетов: ' || NVL(v_TicketsCount, 0));
        DBMS_OUTPUT.PUT_LINE('Стоимость всего: ' || NVL(v_TotalPrice, 0));
    END LOOP;

    CLOSE cur_Res;

EXCEPTION
    WHEN e_UserBlocked THEN
        RETURN;
    WHEN VALUE_ERROR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка преобразования типов: ' || SQLERRM);
        RETURN;
    WHEN INVALID_CURSOR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка курсора: ' || SQLERRM);
        RETURN;
    WHEN CURSOR_ALREADY_OPEN THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Курсор уже открыт: ' || SQLERRM);
        RETURN;
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при просмотре броней: ' || SQLERRM);
        RETURN;
END ViewMyReservations;
/


CREATE OR REPLACE PROCEDURE FilterAttractions(
    p_MinPrice IN NUMBER DEFAULT NULL,
    p_MaxPrice IN NUMBER DEFAULT NULL,
    p_MinAge IN NUMBER DEFAULT NULL,
    p_MaxAge IN NUMBER DEFAULT NULL,
    p_MinFearLevel IN NUMBER DEFAULT NULL,
    p_MaxFearLevel IN NUMBER DEFAULT NULL,
    p_Category_ID IN NUMBER DEFAULT NULL,
    p_NamePattern IN NVARCHAR2 DEFAULT NULL
) AS
    v_Attraction_ID     Attractions.Attraction_ID%TYPE;
    v_NameAttraction    Attractions.NameAttraction%TYPE;
    v_AgeLimit          Attractions.AgeLimit%TYPE;
    v_FearLevel         Attractions.FearLevel%TYPE;
    v_PopularityScore   Attractions.PopularityScore%TYPE;
    v_Category_ID       AttractionsCategory.Category_ID%TYPE;
    v_NameCategory      AttractionsCategory.NameCategory%TYPE;
    v_MinPrice          NUMBER;
    v_MaxPrice          NUMBER;
    v_AvgPrice          NUMBER;
    v_AvailableTickets  NUMBER;

    CURSOR cur_Filt IS
        SELECT DISTINCT
            a.Attraction_ID,
            a.NameAttraction,
            a.AgeLimit,
            a.FearLevel,
            a.PopularityScore,
            ac.Category_ID,
            ac.NameCategory,
            MIN(t.Price) AS MinPrice,
            MAX(t.Price) AS MaxPrice,
            AVG(t.Price) AS AvgPrice,
            SUM(t.TotalCount) AS AvailableTickets
        FROM Attractions a
        JOIN AttractionsCategory ac ON a.Category_ID = ac.Category_ID
        LEFT JOIN Tickets t ON a.Attraction_ID = t.Attraction_ID
        WHERE 1=1
            AND (p_MinPrice IS NULL OR EXISTS (
                    SELECT 1 FROM Tickets t2 
                    WHERE t2.Attraction_ID = a.Attraction_ID 
                    AND t2.Price >= p_MinPrice
                ))
            AND (p_MaxPrice IS NULL OR EXISTS (
                    SELECT 1 FROM Tickets t2 
                    WHERE t2.Attraction_ID = a.Attraction_ID 
                    AND t2.Price <= p_MaxPrice
                ))
            AND (p_MinAge IS NULL OR a.AgeLimit >= p_MinAge)
            AND (p_MaxAge IS NULL OR a.AgeLimit <= p_MaxAge)
            AND (p_MinFearLevel IS NULL OR a.FearLevel >= p_MinFearLevel)
            AND (p_MaxFearLevel IS NULL OR a.FearLevel <= p_MaxFearLevel)
            AND (p_Category_ID IS NULL OR a.Category_ID = p_Category_ID)
            AND (p_NamePattern IS NULL OR UPPER(a.NameAttraction) LIKE UPPER('%' || p_NamePattern || '%'))
        GROUP BY 
            a.Attraction_ID,
            a.NameAttraction,
            a.AgeLimit,
            a.FearLevel,
            a.PopularityScore,
            ac.Category_ID,
            ac.NameCategory
        ORDER BY a.PopularityScore DESC, a.NameAttraction;
BEGIN
    OPEN cur_Filt;
    LOOP
        FETCH cur_Filt INTO 
            v_Attraction_ID,
            v_NameAttraction,
            v_AgeLimit,
            v_FearLevel,
            v_PopularityScore,
            v_Category_ID,
            v_NameCategory,
            v_MinPrice,
            v_MaxPrice,
            v_AvgPrice,
            v_AvailableTickets;

        EXIT WHEN cur_Filt%NOTFOUND;

        DBMS_OUTPUT.PUT_LINE('----------------------------------------');
        DBMS_OUTPUT.PUT_LINE('ID: ' || v_Attraction_ID);
        DBMS_OUTPUT.PUT_LINE('Название: ' || v_NameAttraction);
        DBMS_OUTPUT.PUT_LINE('Возраст: ' || v_AgeLimit);
        DBMS_OUTPUT.PUT_LINE('Страх: ' || v_FearLevel);
        DBMS_OUTPUT.PUT_LINE('Популярность: ' || v_PopularityScore);
        DBMS_OUTPUT.PUT_LINE('Категория: ' || v_Category_ID || ' - ' || v_NameCategory);
        DBMS_OUTPUT.PUT_LINE('Мин. цена: ' || NVL(v_MinPrice, 0));
        DBMS_OUTPUT.PUT_LINE('Макс. цена: ' || NVL(v_MaxPrice, 0));
        DBMS_OUTPUT.PUT_LINE('Сред. цена: ' || NVL(v_AvgPrice, 0));
        DBMS_OUTPUT.PUT_LINE('Доступных билетов: ' || NVL(v_AvailableTickets, 0));
    END LOOP;

    CLOSE cur_Filt;

EXCEPTION
    WHEN VALUE_ERROR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка преобразования типов: ' || SQLERRM);
        RETURN;
    WHEN INVALID_NUMBER THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Некорректное числовое значение: ' || SQLERRM);
        RETURN;
    WHEN INVALID_CURSOR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка курсора: ' || SQLERRM);
        RETURN;
    WHEN CURSOR_ALREADY_OPEN THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Курсор уже открыт: ' || SQLERRM);
        RETURN;
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка фильтрации: ' || SQLERRM);
        RETURN;
END FilterAttractions;
/

CREATE OR REPLACE PROCEDURE ViewAllAttractions
AS
    v_Attraction_ID     Attractions.Attraction_ID%TYPE;
    v_NameAttraction    Attractions.NameAttraction%TYPE;
    v_AgeLimit          Attractions.AgeLimit%TYPE;
    v_FearLevel         Attractions.FearLevel%TYPE;
    v_PopularityScore   Attractions.PopularityScore%TYPE;
    v_Category_ID       AttractionsCategory.Category_ID%TYPE;
    v_NameCategory      AttractionsCategory.NameCategory%TYPE;
    v_MinPrice          NUMBER;
    v_MaxPrice          NUMBER;
    v_AvgPrice          NUMBER;
    v_AvailableTickets  NUMBER;

    CURSOR cur_Attr IS
        SELECT 
            a.Attraction_ID,
            a.NameAttraction,
            a.AgeLimit,
            a.FearLevel,
            a.PopularityScore,
            ac.Category_ID,
            ac.NameCategory,
            NVL(MIN(t.Price), 0) AS MinPrice,
            NVL(MAX(t.Price), 0) AS MaxPrice,
            NVL(AVG(t.Price), 0) AS AvgPrice,
            NVL(SUM(t.TotalCount), 0) AS AvailableTickets
        FROM Attractions a
        JOIN AttractionsCategory ac ON a.Category_ID = ac.Category_ID
        LEFT JOIN Tickets t ON a.Attraction_ID = t.Attraction_ID
        GROUP BY 
            a.Attraction_ID,
            a.NameAttraction,
            a.AgeLimit,
            a.FearLevel,
            a.PopularityScore,
            ac.Category_ID,
            ac.NameCategory
        ORDER BY a.PopularityScore DESC, a.NameAttraction;
BEGIN
    OPEN cur_Attr;
    LOOP
        FETCH cur_Attr INTO
            v_Attraction_ID,
            v_NameAttraction,
            v_AgeLimit,
            v_FearLevel,
            v_PopularityScore,
            v_Category_ID,
            v_NameCategory,
            v_MinPrice,
            v_MaxPrice,
            v_AvgPrice,
            v_AvailableTickets;

        EXIT WHEN cur_Attr%NOTFOUND;

        DBMS_OUTPUT.PUT_LINE('----------------------------------------');
        DBMS_OUTPUT.PUT_LINE('ID: ' || v_Attraction_ID);
        DBMS_OUTPUT.PUT_LINE('Название: ' || v_NameAttraction);
        DBMS_OUTPUT.PUT_LINE('Возраст: ' || v_AgeLimit);
        DBMS_OUTPUT.PUT_LINE('Страх: ' || v_FearLevel);
        DBMS_OUTPUT.PUT_LINE('Популярность: ' || v_PopularityScore);
        DBMS_OUTPUT.PUT_LINE('Категория: ' || v_Category_ID || ' - ' || v_NameCategory);
        DBMS_OUTPUT.PUT_LINE('Мин. цена: ' || v_MinPrice);
        DBMS_OUTPUT.PUT_LINE('Макс. цена: ' || v_MaxPrice);
        DBMS_OUTPUT.PUT_LINE('Сред. цена: ' || v_AvgPrice);
        DBMS_OUTPUT.PUT_LINE('Доступно билетов: ' || v_AvailableTickets);
    END LOOP;

    CLOSE cur_Attr;

EXCEPTION
    WHEN VALUE_ERROR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка преобразования типов данных: ' || SQLERRM);
        RETURN;
    WHEN INVALID_CURSOR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка работы с курсором: ' || SQLERRM);
        RETURN;
    WHEN CURSOR_ALREADY_OPEN THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Курсор уже открыт: ' || SQLERRM);
        RETURN;
    WHEN STORAGE_ERROR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Недостаточно памяти: ' || SQLERRM);
        RETURN;
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при просмотре аттракционов: ' || SQLERRM);
        RETURN;
END ViewAllAttractions;
/

CREATE OR REPLACE PROCEDURE TopUpBalance(
    p_UserId IN NUMBER,
    p_Amount IN NUMBER
) AS
    v_Balance NUMBER;
    v_IsActive NUMBER;
BEGIN
    BEGIN
        SELECT Balance, IsActive
        INTO v_Balance, v_IsActive
        FROM Users
        WHERE User_ID = p_UserId
        FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь с ID ' || p_UserId || ' не найден');
            RETURN;
        WHEN TOO_MANY_ROWS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько пользователей с ID ' || p_UserId);
            RETURN;
    END;

    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь с ID ' || p_UserId || ' заблокирован');
        RETURN;
    END IF;

    IF p_Amount <= 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Сумма пополнения должна быть положительной, введено ' || p_Amount);
        RETURN;
    END IF;

    BEGIN
        UPDATE Users
        SET Balance = Balance + p_Amount
        WHERE User_ID = p_UserId;

        DBMS_OUTPUT.PUT_LINE('Баланс пользователя с ID ' || p_UserId || ' успешно увеличен на ' || p_Amount || '. Новый баланс: ' || (v_Balance + p_Amount));

        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при обновлении баланса: ' || SQLERRM);
            ROLLBACK;
            RETURN;
    END;

EXCEPTION
    WHEN VALUE_ERROR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Некорректное значение: ' || SQLERRM);
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Общая ошибка: ' || SQLERRM);
        ROLLBACK;
END TopUpBalance;
/

COMMIT;

CREATE OR REPLACE PROCEDURE UpdateUserUsers(
    p_UserID NUMBER,
    p_Fullname NCHAR,
    p_DateBirth DATE DEFAULT NULL,
    p_Password NCHAR DEFAULT NULL
) IS
    v_IsActive NUMBER;
BEGIN
    -- Проверка существования и статуса пользователя
    BEGIN
        SELECT IsActive
        INTO v_IsActive
        FROM Users
        WHERE User_ID = p_UserID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь с ID=' || p_UserID || ' не найден');
            RETURN;
        WHEN TOO_MANY_ROWS THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько пользователей с ID=' || p_UserID);
            RETURN;
    END;

    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Заблокированный пользователь не может изменять данные');
        RETURN;
    END IF;

    -- Проверка даты рождения
    IF p_DateBirth IS NOT NULL AND p_DateBirth > TRUNC(SYSDATE) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Дата рождения не может быть в будущем');
        RETURN;
    END IF;

    -- Обновление данных
    UPDATE Users
    SET Fullname = p_Fullname,
        DateBirth = NVL(p_DateBirth, DateBirth),
        Password_Hash = NVL(
            CASE 
                WHEN p_Password IS NOT NULL AND TRIM(p_Password) <> '' 
                THEN STANDARD_HASH(p_Password, 'SHA256') 
            END,
            Password_Hash
        )
    WHERE User_ID = p_UserID;

    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Пользователь с ID=' || p_UserID || ' не найден');
        ROLLBACK;
        RETURN;
    END IF;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Обновлён пользователь с ID=' || p_UserID);

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/
