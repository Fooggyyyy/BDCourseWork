CREATE OR REPLACE PROCEDURE SellTicket(
    p_Ticket_ID       IN NUMBER,
    p_Reservation_ID  IN NUMBER,
    p_Salesman_ID     IN NUMBER
) IS
    v_TicketPrice               NUMBER;
    v_TicketAvailable           NUMBER;
    v_TicketAttraction_ID       NUMBER;

    v_User_ID                   NUMBER;
    v_UserBalance               NUMBER;
    v_ReservationAttraction_ID  NUMBER;
    v_ReservationDate           DATE;
    v_UserIsActive              NUMBER;

    v_SalesmanActive            NUMBER;
    v_AssignedCount             NUMBER;
    v_AlreadySold               NUMBER;

    v_UserFullName              VARCHAR2(200);
    v_AttractionName            VARCHAR2(200);
BEGIN
    -- Проверка статуса продавца
    SELECT IsActive INTO v_SalesmanActive
    FROM Salesmans
    WHERE Salesman_ID = p_Salesman_ID;

    IF v_SalesmanActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец заблокирован');
        RETURN;
    END IF;

    -- Проверка информации о билете
    SELECT Price, TotalCount, Attraction_ID
    INTO v_TicketPrice, v_TicketAvailable, v_TicketAttraction_ID
    FROM Tickets
    WHERE Ticket_ID = p_Ticket_ID;

    IF v_TicketAvailable <= 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нет доступных билетов');
        RETURN;
    END IF;

    -- Проверка резервации и пользователя
    SELECT User_ID, DateReservation, Attraction_ID
    INTO v_User_ID, v_ReservationDate, v_ReservationAttraction_ID
    FROM Reservations
    WHERE Reservation_ID = p_Reservation_ID;

    -- Проверка блокировки пользователя
    SELECT IsActive INTO v_UserIsActive
    FROM Users
    WHERE User_ID = v_User_ID;

    IF v_UserIsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь заблокирован');
        RETURN;
    END IF;

    IF v_ReservationDate < TRUNC(SYSDATE) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Резервация на прошедшую дату');
        RETURN;
    END IF;

    IF v_TicketAttraction_ID != v_ReservationAttraction_ID THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Билет не соответствует аттракциону');
        RETURN;
    END IF;

    SELECT COUNT(*)
    INTO v_AlreadySold
    FROM TicketsSales
    WHERE Reservation_ID = p_Reservation_ID;

    IF v_AlreadySold > 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: По данной резервации билет уже продан');
        RETURN;
    END IF;

    SELECT COUNT(*)
    INTO v_AssignedCount
    FROM AttractionsSalesmans
    WHERE Attraction_ID = v_ReservationAttraction_ID
      AND Salesman_ID   = p_Salesman_ID;

    IF v_AssignedCount = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец не закреплён за аттракционом');
        RETURN;
    END IF;

    -- Проверка баланса пользователя
    SELECT Balance
    INTO v_UserBalance
    FROM Users
    WHERE User_ID = v_User_ID;

    IF v_UserBalance < v_TicketPrice THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Недостаточно средств');
        RETURN;
    END IF;

    -- Продажа билета
    INSERT INTO TicketsSales (Ticket_ID, Reservation_ID, Salesman_ID)
    VALUES (p_Ticket_ID, p_Reservation_ID, p_Salesman_ID);

    UPDATE Tickets
    SET TotalCount = TotalCount - 1
    WHERE Ticket_ID = p_Ticket_ID;

    UPDATE Users
    SET Balance = Balance - v_TicketPrice
    WHERE User_ID = v_User_ID;

    SELECT Fullname INTO v_UserFullName FROM Users WHERE User_ID = v_User_ID;
    SELECT NameAttraction INTO v_AttractionName FROM Attractions WHERE Attraction_ID = v_ReservationAttraction_ID;

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Билет успешно продан');
    DBMS_OUTPUT.PUT_LINE('Покупатель: ' || v_UserFullName);
    DBMS_OUTPUT.PUT_LINE('Аттракцион: ' || v_AttractionName);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Данные не найдены');
    WHEN TOO_MANY_ROWS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Некорректные данные (дубликаты)');
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END SellTicket;
/


CREATE OR REPLACE PROCEDURE CancelTicketSale(
    p_TicketSales_ID IN NUMBER,
    p_Salesman_ID IN NUMBER
) AS
    v_Ticket_ID NUMBER;
    v_TicketPrice NUMBER;
    v_User_ID NUMBER;
    v_SalesmanActive NUMBER;
    v_UserActive NUMBER;
    v_SalesmanCheck NUMBER;
    v_Reservation_ID NUMBER;
BEGIN
    SELECT Ticket_ID, Reservation_ID, Salesman_ID 
    INTO v_Ticket_ID, v_Reservation_ID, v_SalesmanCheck
    FROM TicketsSales
    WHERE TicketSales_ID = p_TicketSales_ID;

    -- Проверка блокировки продавца
    SELECT IsActive INTO v_SalesmanActive
    FROM Salesmans
    WHERE Salesman_ID = p_Salesman_ID;

    IF v_SalesmanActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец заблокирован'); 
        RETURN;
    END IF;

    IF v_SalesmanCheck != p_Salesman_ID THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Вы можете отменять только свои продажи'); 
        RETURN;
    END IF;

    SELECT Price INTO v_TicketPrice FROM Tickets WHERE Ticket_ID = v_Ticket_ID;

    SELECT User_ID INTO v_User_ID FROM Reservations WHERE Reservation_ID = v_Reservation_ID;

    -- Проверка блокировки пользователя
    SELECT IsActive INTO v_UserActive FROM Users WHERE User_ID = v_User_ID;
    IF v_UserActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь заблокирован');
        RETURN;
    END IF;

    UPDATE Tickets SET TotalCount = TotalCount + 1 WHERE Ticket_ID = v_Ticket_ID;
    UPDATE Users SET Balance = Balance + v_TicketPrice WHERE User_ID = v_User_ID;
    DELETE FROM TicketsSales WHERE TicketSales_ID = p_TicketSales_ID;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Билет успешно отменен');

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продажа, билет или пользователь не найдены');
    WHEN TOO_MANY_ROWS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей продажи');
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END CancelTicketSale;
/

CREATE OR REPLACE PROCEDURE UpdateTicketSale(
    p_TicketSales_ID IN NUMBER,
    p_Salesman_ID IN NUMBER,
    p_NewTicket_ID IN NUMBER DEFAULT NULL
) AS
    v_CurrentTicket_ID NUMBER;
    v_CurrentPrice NUMBER;
    v_NewPrice NUMBER;
    v_User_ID NUMBER;
    v_SalesmanActive NUMBER;
    v_UserActive NUMBER;
    v_SalesmanCheck NUMBER;
    v_Reservation_ID NUMBER;
    v_NewAvailableCount NUMBER;
BEGIN
    SELECT Ticket_ID, Reservation_ID, Salesman_ID 
    INTO v_CurrentTicket_ID, v_Reservation_ID, v_SalesmanCheck
    FROM TicketsSales
    WHERE TicketSales_ID = p_TicketSales_ID;

    -- Проверка блокировки продавца
    SELECT IsActive INTO v_SalesmanActive
    FROM Salesmans
    WHERE Salesman_ID = p_Salesman_ID;

    IF v_SalesmanActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец заблокирован'); 
        RETURN;
    END IF;

    IF v_SalesmanCheck != p_Salesman_ID THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Вы можете изменять только свои продажи'); 
        RETURN;
    END IF;

    -- Проверка блокировки пользователя
    SELECT User_ID INTO v_User_ID FROM Reservations WHERE Reservation_ID = v_Reservation_ID;
    SELECT IsActive INTO v_UserActive FROM Users WHERE User_ID = v_User_ID;
    IF v_UserActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь заблокирован');
        RETURN;
    END IF;

    -- Основная логика обновления
    IF p_NewTicket_ID IS NOT NULL AND p_NewTicket_ID != v_CurrentTicket_ID THEN
        SELECT TotalCount INTO v_NewAvailableCount FROM Tickets WHERE Ticket_ID = p_NewTicket_ID;
        IF v_NewAvailableCount <= 0 THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нет доступных билетов выбранного типа'); 
            RETURN;
        END IF;

        SELECT Price INTO v_CurrentPrice FROM Tickets WHERE Ticket_ID = v_CurrentTicket_ID;
        SELECT Price INTO v_NewPrice FROM Tickets WHERE Ticket_ID = p_NewTicket_ID;

        IF v_NewPrice > v_CurrentPrice THEN
            UPDATE Users SET Balance = Balance - (v_NewPrice - v_CurrentPrice) WHERE User_ID = v_User_ID;
        ELSE
            UPDATE Users SET Balance = Balance + (v_CurrentPrice - v_NewPrice) WHERE User_ID = v_User_ID;
        END IF;

        UPDATE Tickets SET TotalCount = TotalCount + 1 WHERE Ticket_ID = v_CurrentTicket_ID;
        UPDATE Tickets SET TotalCount = TotalCount - 1 WHERE Ticket_ID = p_NewTicket_ID;
        UPDATE TicketsSales SET Ticket_ID = p_NewTicket_ID WHERE TicketSales_ID = p_TicketSales_ID;
    END IF;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Продажа успешно обновлена');

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продажа, билет или пользователь не найдены'); 
    WHEN TOO_MANY_ROWS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей'); 
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM); 
END UpdateTicketSale;
/

CREATE OR REPLACE PROCEDURE ViewAssignedAttractions(
    p_Salesman_ID IN NUMBER
) AS
    v_IsActive NUMBER;
BEGIN
    SELECT IsActive INTO v_IsActive
    FROM Salesmans
    WHERE Salesman_ID = p_Salesman_ID;

    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец заблокирован'); 
        RETURN;
    END IF;

    FOR rec IN (
        SELECT 
            a.Attraction_ID,
            a.NameAttraction,
            a.AgeLimit,
            a.FearLevel,
            a.PopularityScore,
            ac.NameCategory,
            asa.AssignedDate,
            NVL((SELECT SUM(TotalCount) FROM Tickets t WHERE t.Attraction_ID = a.Attraction_ID), 0) AS AvailableTickets
        FROM Attractions a
        JOIN AttractionsCategory ac ON a.Category_ID = ac.Category_ID
        JOIN AttractionsSalesmans asa ON a.Attraction_ID = asa.Attraction_ID
        WHERE asa.Salesman_ID = p_Salesman_ID
        ORDER BY asa.AssignedDate DESC, a.PopularityScore DESC
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(
            'ID: ' || rec.Attraction_ID || 
            ', Name: ' || RTRIM(rec.NameAttraction) || 
            ', AgeLimit: ' || rec.AgeLimit || 
            ', FearLevel: ' || rec.FearLevel || 
            ', Popularity: ' || rec.PopularityScore || 
            ', Category: ' || RTRIM(rec.NameCategory) || 
            ', AssignedDate: ' || TO_CHAR(rec.AssignedDate, 'YYYY-MM-DD') || 
            ', AvailableTickets: ' || rec.AvailableTickets
        );
    END LOOP;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец не найден');
    WHEN TOO_MANY_ROWS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей продавца');
    WHEN VALUE_ERROR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка преобразования типов данных');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при просмотре назначенных аттракционов: '  || SQLERRM);
END ViewAssignedAttractions;

CREATE OR REPLACE PROCEDURE ViewMySales(
    p_Salesman_ID IN NUMBER
) AS
    v_IsActive NUMBER;
BEGIN
    SELECT IsActive INTO v_IsActive
    FROM Salesmans
    WHERE Salesman_ID = p_Salesman_ID;

    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец заблокирован'); 
        RETURN;
    END IF;

    FOR rec IN (
        SELECT 
            ts.TicketSales_ID,
            ts.Ticket_ID,
            t.Price,
            a.NameAttraction,
            u.Fullname AS UserName,
            r.DateReservation,
            ts.Salesman_ID
        FROM TicketsSales ts
        JOIN Tickets t ON ts.Ticket_ID = t.Ticket_ID
        JOIN Reservations r ON ts.Reservation_ID = r.Reservation_ID
        JOIN Attractions a ON r.Attraction_ID = a.Attraction_ID
        JOIN Users u ON r.User_ID = u.User_ID
        WHERE ts.Salesman_ID = p_Salesman_ID
        ORDER BY r.DateReservation DESC
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(
            'SaleID: ' || rec.TicketSales_ID || 
            ', TicketID: ' || rec.Ticket_ID || 
            ', Price: ' || rec.Price || 
            ', Attraction: ' || RTRIM(rec.NameAttraction) || 
            ', User: ' || RTRIM(rec.UserName) || 
            ', Date: ' || TO_CHAR(rec.DateReservation, 'YYYY-MM-DD')
        );
    END LOOP;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец не найден');
    WHEN TOO_MANY_ROWS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей продавца');
    WHEN VALUE_ERROR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка преобразования типов данных');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при просмотре продаж: '  || SQLERRM);
END ViewMySales;


CREATE OR REPLACE PROCEDURE ViewReservationsByAttractions(
    p_Salesman_ID IN NUMBER
) AS
    v_IsActive NUMBER;
BEGIN
    SELECT IsActive INTO v_IsActive
    FROM Salesmans
    WHERE Salesman_ID = p_Salesman_ID;

    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец заблокирован'); 
        RETURN;
    END IF;

    FOR rec IN (
        SELECT 
            r.Reservation_ID,
            r.DateReservation,
            a.NameAttraction,
            u.Fullname AS UserName,
            u.User_ID,
            NVL((SELECT COUNT(*) FROM TicketsSales ts WHERE ts.Reservation_ID = r.Reservation_ID), 0) AS TicketsSold,
            NVL((SELECT SUM(t.Price) FROM TicketsSales ts 
                 JOIN Tickets t ON ts.Ticket_ID = t.Ticket_ID 
                 WHERE ts.Reservation_ID = r.Reservation_ID), 0) AS TotalPrice
        FROM Reservations r
        JOIN Attractions a ON r.Attraction_ID = a.Attraction_ID
        JOIN Users u ON r.User_ID = u.User_ID
        JOIN AttractionsSalesmans asa ON a.Attraction_ID = asa.Attraction_ID
        WHERE asa.Salesman_ID = p_Salesman_ID
        ORDER BY r.DateReservation DESC
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(
            'ReservationID: ' || rec.Reservation_ID ||
            ', Date: ' || TO_CHAR(rec.DateReservation, 'YYYY-MM-DD') ||
            ', Attraction: ' || RTRIM(rec.NameAttraction) ||
            ', User: ' || RTRIM(rec.UserName) ||
            ', UserID: ' || rec.User_ID ||
            ', TicketsSold: ' || rec.TicketsSold ||
            ', TotalPrice: ' || rec.TotalPrice
        );
    END LOOP;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец не найден');
    WHEN TOO_MANY_ROWS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Найдено несколько записей продавца');
    WHEN VALUE_ERROR THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка преобразования типов данных');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Ошибка при просмотре броней по аттракционам: ' || SQLERRM);
END ViewReservationsByAttractions;

CREATE OR REPLACE PROCEDURE GenerateSalesmanAnalytics(
    p_Salesman_ID IN NUMBER,
    p_PeriodStart IN DATE DEFAULT NULL,
    p_PeriodEnd IN DATE DEFAULT NULL,
    p_FilterID IN NUMBER DEFAULT NULL
) AS
    v_IsActive NUMBER;
    v_StartDate DATE;
    v_EndDate DATE;
    v_BestAttraction_ID NUMBER;
    v_TotalTickets NUMBER := 0;
    v_TotalRevenue NUMBER := 0;
BEGIN
    SELECT IsActive INTO v_IsActive
    FROM Salesmans
    WHERE Salesman_ID = p_Salesman_ID;

    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: продавец заблокирован');
        RETURN;
    END IF;

    v_StartDate := NVL(p_PeriodStart, TRUNC(SYSDATE, 'MM'));
    v_EndDate := NVL(p_PeriodEnd, SYSDATE);

    IF v_StartDate > v_EndDate THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: начало периода не может быть позже конца');
        RETURN;
    END IF;

    SELECT NVL(COUNT(*),0), NVL(SUM(t.Price),0)
    INTO v_TotalTickets, v_TotalRevenue
    FROM TicketsSales ts
    JOIN Tickets t ON ts.Ticket_ID = t.Ticket_ID
    JOIN Reservations r ON ts.Reservation_ID = r.Reservation_ID
    JOIN Attractions a ON t.Attraction_ID = a.Attraction_ID
    LEFT JOIN Filters f ON f.Filter_ID = p_FilterID
    WHERE ts.Salesman_ID = p_Salesman_ID
      AND r.DateReservation BETWEEN v_StartDate AND v_EndDate
      AND (p_FilterID IS NULL 
           OR (f.FilterType = 'Age' AND a.AgeLimit BETWEEN f.MinValue AND f.MaxValue)
           OR (f.FilterType = 'Fear' AND a.FearLevel BETWEEN f.MinValue AND f.MaxValue)
           OR (f.FilterType = 'Price' AND t.Price BETWEEN f.MinValue AND f.MaxValue));

    BEGIN
        SELECT Attraction_ID INTO v_BestAttraction_ID
        FROM (
            SELECT t.Attraction_ID, COUNT(*) AS cnt
            FROM TicketsSales ts
            JOIN Tickets t ON ts.Ticket_ID = t.Ticket_ID
            JOIN Reservations r ON ts.Reservation_ID = r.Reservation_ID
            JOIN Attractions a ON t.Attraction_ID = a.Attraction_ID
            LEFT JOIN Filters f ON f.Filter_ID = p_FilterID
            WHERE ts.Salesman_ID = p_Salesman_ID
              AND r.DateReservation BETWEEN v_StartDate AND v_EndDate
              AND (p_FilterID IS NULL 
                   OR (f.FilterType = 'Age' AND a.AgeLimit BETWEEN f.MinValue AND f.MaxValue)
                   OR (f.FilterType = 'Fear' AND a.FearLevel BETWEEN f.MinValue AND f.MaxValue)
                   OR (f.FilterType = 'Price' AND t.Price BETWEEN f.MinValue AND f.MaxValue))
            GROUP BY t.Attraction_ID
            ORDER BY cnt DESC
        ) WHERE ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            v_BestAttraction_ID := NULL;
    END;

    IF p_FilterID IS NOT NULL AND v_BestAttraction_ID IS NOT NULL AND v_TotalTickets > 0 THEN
        MERGE INTO AnalyticsSalesman a
        USING (
            SELECT p_Salesman_ID AS Salesman_ID,
                   v_BestAttraction_ID AS BestSellingAttraction_ID,
                   p_FilterID AS FilterID,
                   v_StartDate AS PeriodStart,
                   v_EndDate AS PeriodEnd
            FROM dual
        ) src
        ON (a.Salesman_ID = src.Salesman_ID
            AND a.PeriodStart = src.PeriodStart
            AND a.PeriodEnd = src.PeriodEnd
            AND a.FilterID = src.FilterID)
        WHEN MATCHED THEN
            UPDATE SET TotalTicketsSold = v_TotalTickets,
                       TotalRevenue = v_TotalRevenue
        WHEN NOT MATCHED THEN
            INSERT (Salesman_ID, BestSellingAttraction_ID, FilterID, PeriodStart, PeriodEnd, TotalTicketsSold, TotalRevenue)
            VALUES (src.Salesman_ID, src.BestSellingAttraction_ID, src.FilterID, src.PeriodStart, src.PeriodEnd, v_TotalTickets, v_TotalRevenue);
    END IF;

    DBMS_OUTPUT.PUT_LINE('Аналитика за период с ' || TO_CHAR(v_StartDate,'DD-MM-YYYY') || ' по ' || TO_CHAR(v_EndDate,'DD-MM-YYYY'));
    DBMS_OUTPUT.PUT_LINE('Общее количество проданных билетов: ' || v_TotalTickets);
    DBMS_OUTPUT.PUT_LINE('Общая выручка: ' || v_TotalRevenue);

    IF v_BestAttraction_ID IS NOT NULL THEN
        DECLARE
            v_AttractionName NCHAR(50);
            v_CategoryName NCHAR(50);
        BEGIN
            SELECT a.NameAttraction, ac.NameCategory
            INTO v_AttractionName, v_CategoryName
            FROM Attractions a
            JOIN AttractionsCategory ac ON a.Category_ID = ac.Category_ID
            WHERE a.Attraction_ID = v_BestAttraction_ID;

            DBMS_OUTPUT.PUT_LINE('Самый продаваемый аттракцион: ' || RTRIM(v_AttractionName) || ' (Категория: ' || RTRIM(v_CategoryName) || ')');
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                NULL;
        END;
    ELSE
        DBMS_OUTPUT.PUT_LINE('Нет продаж за указанный период.');
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        IF SQLCODE = -1403 THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: данные не найдены');
        ELSE
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
        END IF;
        RETURN;
END GenerateSalesmanAnalytics;
