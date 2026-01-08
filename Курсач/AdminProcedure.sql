CREATE OR REPLACE PROCEDURE InsertLargeAttractionsSimple
AS
BEGIN
    FOR i IN 1..100000 LOOP
        INSERT INTO Attractions (Category_ID, AgeLimit, NameAttraction, FearLevel, PopularityScore)
        VALUES (
            1,      
            0,                   
            'Аттракцион ' || i,  
            0,                   
            0                     
        );
        
        IF MOD(i, 1000) = 0 THEN
            COMMIT; 
        END IF;
    END LOOP;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Вставлено 100000 записей в таблицу Attractions');
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Ошибка вставки: ' || SQLERRM);
END InsertLargeAttractionsSimple;
/


CREATE OR REPLACE PROCEDURE ExportAnalyticsAdminJSON IS
    v_file UTL_FILE.FILE_TYPE;
BEGIN
    v_file := UTL_FILE.FOPEN(
        location => 'JSON_DIR',
        filename => 'attractions.json',
        open_mode => 'w',
        max_linesize => 32767
    );
    FOR rec IN (
        SELECT Attraction_ID, Category_ID, AgeLimit, NameAttraction, FearLevel, PopularityScore
        FROM Attractions
        WHERE ROWNUM <= 1000
    ) LOOP
        UTL_FILE.PUT_LINE(v_file,
            '{' ||
            '"Attraction_ID":'   || rec.Attraction_ID || ',' ||
            '"Category_ID":'     || rec.Category_ID   || ',' ||
            '"AgeLimit":'        || NVL(rec.AgeLimit,0) || ',' ||
            '"NameAttraction":'  || '"' || REPLACE(TRIM(rec.NameAttraction), '"', '""') || '"' || ',' ||
            '"FearLevel":'       || NVL(rec.FearLevel,0) || ',' ||
            '"PopularityScore":' || NVL(rec.PopularityScore,0) ||
            '}'
        );
    END LOOP;

    UTL_FILE.FCLOSE(v_file);
    DBMS_OUTPUT.PUT_LINE('JSON created successfully.');
EXCEPTION
    WHEN OTHERS THEN
        IF UTL_FILE.IS_OPEN(v_file) THEN
            UTL_FILE.FCLOSE(v_file);
        END IF;
        DBMS_OUTPUT.PUT_LINE('Warning: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE import_attractions_json IS
    v_file   UTL_FILE.FILE_TYPE;
    v_buffer VARCHAR2(32767);
BEGIN
    -- Открываем файл на чтение
    v_file := UTL_FILE.FOPEN('JSON_DIR', 'attractions.json', 'r');

    LOOP
        BEGIN
            UTL_FILE.GET_LINE(v_file, v_buffer);
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                EXIT; -- конец файла
        END;

        -- Убираем невидимые символы и пробелы
        v_buffer := TRIM(REPLACE(REPLACE(v_buffer, CHR(10), ''), CHR(13), ''));

        -- Пропускаем пустые строки
        IF v_buffer IS NULL OR LENGTH(v_buffer) = 0 THEN
            CONTINUE;
        END IF;

        BEGIN
            -- MERGE для безопасного обновления/вставки
            MERGE INTO Attractions a
            USING (
                SELECT 
                    JSON_VALUE(v_buffer, '$.Attraction_ID') AS Attraction_ID,
                    JSON_VALUE(v_buffer, '$.Category_ID') AS Category_ID,
                    NVL(JSON_VALUE(v_buffer, '$.AgeLimit'), 0) AS AgeLimit,
                    NVL(TO_NCHAR(TRIM(SUBSTR(JSON_VALUE(v_buffer, '$.NameAttraction'),1,50))), 'Unknown') AS NameAttraction,
                    NVL(JSON_VALUE(v_buffer, '$.FearLevel'), 0) AS FearLevel,
                    NVL(JSON_VALUE(v_buffer, '$.PopularityScore'), 0) AS PopularityScore
                FROM dual
            ) src
            ON (a.Attraction_ID = src.Attraction_ID)
            WHEN MATCHED THEN
                UPDATE SET 
                    a.Category_ID = src.Category_ID,
                    a.AgeLimit = src.AgeLimit,
                    a.NameAttraction = src.NameAttraction,
                    a.FearLevel = src.FearLevel,
                    a.PopularityScore = src.PopularityScore
            WHEN NOT MATCHED THEN
                INSERT (Attraction_ID, Category_ID, AgeLimit, NameAttraction, FearLevel, PopularityScore)
                VALUES (src.Attraction_ID, src.Category_ID, src.AgeLimit, src.NameAttraction, src.FearLevel, src.PopularityScore);
        EXCEPTION
            WHEN OTHERS THEN
                DBMS_OUTPUT.PUT_LINE('Ошибка обработки строки: ' || SQLERRM);
        END;
    END LOOP;

    -- Закрываем файл и коммитим изменения
    UTL_FILE.FCLOSE(v_file);
    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Импорт аттракционов завершен успешно.');

EXCEPTION
    WHEN OTHERS THEN
        -- Корректное закрытие файла при ошибке
        IF UTL_FILE.IS_OPEN(v_file) THEN
            UTL_FILE.FCLOSE(v_file);
        END IF;
        DBMS_OUTPUT.PUT_LINE('Ошибка импорта: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE AddUser(
    p_Fullname NCHAR,
    p_DateBirth DATE,
    p_Password NCHAR
) IS
    v_UserID NUMBER;
BEGIN
    IF p_DateBirth > TRUNC(SYSDATE) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Дата рождения не может быть в будущем');
        RETURN;
    END IF;

    IF p_Password IS NULL OR TRIM(p_Password) = '' THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пароль не может быть пустым');
        RETURN;
    END IF;

    INSERT INTO Users(Fullname, DateBirth, Password_Hash)
    VALUES(
        p_Fullname,
        p_DateBirth,
        STANDARD_HASH(p_Password, 'SHA256')
    )
    RETURNING User_ID INTO v_UserID;

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Создан пользователь с ID=' || v_UserID);
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE UpdateUser(
    p_UserID NUMBER,
    p_Fullname NCHAR,
    p_Balance NUMBER,
    p_DateBirth DATE DEFAULT NULL,
    p_Password NCHAR DEFAULT NULL
) IS
BEGIN
    -- Проверка баланса
    IF p_Balance < 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Баланс не может быть отрицательным');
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
        Balance = p_Balance,
        DateBirth = NVL(p_DateBirth, DateBirth),
        Password_Hash = NVL(RAWTOHEX(STANDARD_HASH(p_Password, 'SHA256')), Password_Hash)
    WHERE User_ID = p_UserID;

    -- Проверка, был ли обновлён пользователь
    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Пользователь с ID=' || p_UserID || ' не найден.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('Обновлен пользователь с ID=' || p_UserID);
        COMMIT;
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE DeleteUser(p_UserID NUMBER) IS
BEGIN
    DELETE FROM Users WHERE User_ID = p_UserID;

    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Пользователь с ID=' || p_UserID || ' не найден.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('Удален пользователь с ID=' || p_UserID);
        COMMIT;
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE GetUsers IS
BEGIN
    FOR rec IN (SELECT * FROM Users) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.User_ID || ', ' || rec.Fullname || ', ' || rec.IsActive);
    END LOOP;
END;
/


CREATE OR REPLACE PROCEDURE AddSalesman(
    p_Fullname   NCHAR,
    p_Password   NCHAR,
    p_HireDate   DATE
) IS
    v_ID NUMBER;
BEGIN
    IF p_HireDate > TRUNC(SYSDATE) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Дата найма не может быть в будущем');
        RETURN;
    END IF;

    IF p_Password IS NULL OR TRIM(p_Password) = '' THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пароль не может быть пустым');
        RETURN;
    END IF;

    INSERT INTO Salesmans (Fullname, Password_Hash, HireDate)
    VALUES (
        p_Fullname,
        STANDARD_HASH(p_Password, 'SHA256'),
        p_HireDate
    )
    RETURNING Salesman_ID INTO v_ID;

    DBMS_OUTPUT.PUT_LINE('Создан продавец с ID=' || v_ID);

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/



CREATE OR REPLACE PROCEDURE UpdateSalesman(p_ID NUMBER, p_Fullname NCHAR) IS
BEGIN
    UPDATE Salesmans SET Fullname = p_Fullname WHERE Salesman_ID = p_ID;
    DBMS_OUTPUT.PUT_LINE('Обновлен продавец с ID=' || p_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE DeleteSalesman(p_ID NUMBER) IS
BEGIN
    DELETE FROM Salesmans WHERE Salesman_ID = p_ID;
    DBMS_OUTPUT.PUT_LINE('Удален продавец с ID=' || p_ID);
END;
/

CREATE OR REPLACE PROCEDURE GetSalesmans IS
BEGIN
    FOR rec IN (SELECT * FROM Salesmans) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.Salesman_ID || ', ' || rec.Fullname || ', ' || rec.IsActive);
    END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE BlockUser(p_UserID NUMBER) IS
BEGIN
    UPDATE Users
    SET IsActive = 0
    WHERE User_ID = p_UserID;

    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь с ID=' || p_UserID || ' не найден');
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('Пользователь заблокирован ID=' || p_UserID);
END;
/
CREATE OR REPLACE PROCEDURE UnblockUser(p_UserID NUMBER) IS
BEGIN
    UPDATE Users
    SET IsActive = 1
    WHERE User_ID = p_UserID;

    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь с ID=' || p_UserID || ' не найден');
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('Пользователь разблокирован ID=' || p_UserID);
END;
/
CREATE OR REPLACE PROCEDURE BlockSalesman(p_ID NUMBER) IS
BEGIN
    UPDATE Salesmans
    SET IsActive = 0
    WHERE Salesman_ID = p_ID;

    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец с ID=' || p_ID || ' не найден');
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('Продавец заблокирован ID=' || p_ID);
END;
/
CREATE OR REPLACE PROCEDURE UnblockSalesman(p_ID NUMBER) IS
BEGIN
    UPDATE Salesmans
    SET IsActive = 1
    WHERE Salesman_ID = p_ID;

    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец с ID=' || p_ID || ' не найден');
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('Продавец разблокирован ID=' || p_ID);
END;
/


CREATE OR REPLACE PROCEDURE AddAttractionsCategory(p_NameCategory NCHAR) IS
    v_ID NUMBER;
BEGIN
    INSERT INTO AttractionsCategory(NameCategory)
    VALUES(p_NameCategory)
    RETURNING Category_ID INTO v_ID;
    DBMS_OUTPUT.PUT_LINE('Создана категория аттракционов ID=' || v_ID);
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Такая категория уже существует');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE GetAttractionsCategory IS
BEGIN
    FOR rec IN (SELECT * FROM AttractionsCategory) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.Category_ID || ', ' || rec.NameCategory);
    END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE UpdateAttractionsCategory(
    p_ID NUMBER,
    p_NameCategory NCHAR
) IS
BEGIN
    UPDATE AttractionsCategory
    SET NameCategory = p_NameCategory
    WHERE Category_ID = p_ID;

    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Категория с ID=' || p_ID || ' не найдена.');
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('Обновлена категория аттракционов ID=' || p_ID);

EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Такая категория уже существует');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE DeleteAttractionsCategory(
    p_ID NUMBER
) IS
BEGIN
    DELETE FROM AttractionsCategory
    WHERE Category_ID = p_ID;

    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Категория с ID=' || p_ID || ' не найдена.');
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('Удалена категория аттракционов ID=' || p_ID);

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE AddAttractions(
    p_CategoryID NUMBER,
    p_AgeLimit NUMBER,
    p_NameAttraction NCHAR,
    p_FearLevel NUMBER
) IS
    v_ID NUMBER;
    v_Count NUMBER;
BEGIN
    IF p_AgeLimit < 0 OR p_AgeLimit > 21 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Неверный возрастной лимит');
        RETURN;
    END IF;

    IF p_FearLevel < 0 OR p_FearLevel > 10 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Уровень страха должен быть 0-10');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count FROM AttractionsCategory WHERE Category_ID = p_CategoryID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Категория не найдена');
        RETURN;
    END IF;

    INSERT INTO Attractions(Category_ID, AgeLimit, NameAttraction, FearLevel, PopularityScore)
    VALUES(p_CategoryID, p_AgeLimit, p_NameAttraction, p_FearLevel, 0)
    RETURNING Attraction_ID INTO v_ID;

    DBMS_OUTPUT.PUT_LINE('Создан аттракцион ID=' || v_ID);
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аттракцион с таким именем уже существует');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE GetAttractions IS
BEGIN
    FOR rec IN (SELECT * FROM Attractions) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.Attraction_ID || ', ' || rec.NameAttraction || ', Категория=' || rec.Category_ID);
    END LOOP;
END;
/
CREATE OR REPLACE PROCEDURE UpdateAttractions(
    p_ID NUMBER,
    p_CategoryID NUMBER,
    p_AgeLimit NUMBER,
    p_NameAttraction NCHAR,
    p_FearLevel NUMBER
) IS
    v_Count NUMBER;
BEGIN
    IF p_AgeLimit < 0 OR p_AgeLimit > 21 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Неверный возрастной лимит');
        RETURN;
    END IF;

    IF p_FearLevel < 0 OR p_FearLevel > 10 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Уровень страха должен быть 0-10');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count FROM AttractionsCategory WHERE Category_ID = p_CategoryID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Категория не найдена');
        RETURN;
    END IF;

    UPDATE Attractions 
    SET Category_ID = p_CategoryID,
        AgeLimit = p_AgeLimit,
        NameAttraction = p_NameAttraction,
        FearLevel = p_FearLevel
    WHERE Attraction_ID = p_ID;

    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Аттракцион с ID=' || p_ID || ' не найден.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('Обновлен аттракцион ID=' || p_ID);
        COMMIT;
    END IF;
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аттракцион с таким именем уже существует');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE DeleteAttractions(
    p_ID NUMBER
) IS
BEGIN
    DELETE FROM Attractions
    WHERE Attraction_ID = p_ID;

    IF SQL%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Аттракцион с ID=' || p_ID || ' не найден.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('Удалён аттракцион ID=' || p_ID);
        COMMIT;
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА при удалении: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE AddTickets(p_AttractionID NUMBER, p_Price NUMBER, p_TotalCount NUMBER) IS
    v_ID NUMBER;
    v_Count NUMBER;
BEGIN
    IF p_Price < 0 OR p_TotalCount < 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Цена и количество не могут быть отрицательными');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count FROM Attractions WHERE Attraction_ID = p_AttractionID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аттракцион не найден');
        RETURN;
    END IF;

    INSERT INTO Tickets(Attraction_ID, Price, TotalCount)
    VALUES(p_AttractionID, p_Price, p_TotalCount)
    RETURNING Ticket_ID INTO v_ID;

    DBMS_OUTPUT.PUT_LINE('Создан билет ID=' || v_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE GetTickets IS
BEGIN
    FOR rec IN (SELECT * FROM Tickets) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.Ticket_ID || ', Аттракцион=' || rec.Attraction_ID || ', Цена=' || rec.Price || ', Количество=' || rec.TotalCount);
    END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE UpdateTickets(
    p_ID NUMBER,
    p_Price NUMBER,
    p_TotalCount NUMBER
) IS
BEGIN
    IF p_Price < 0 OR p_TotalCount < 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Цена и количество не могут быть отрицательными');
        RETURN;
    END IF;

    UPDATE Tickets 
    SET Price = p_Price,
        TotalCount = p_TotalCount
    WHERE Ticket_ID = p_ID;

    DBMS_OUTPUT.PUT_LINE('Обновлен билет ID=' || p_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE DeleteTickets(p_ID NUMBER) IS
    v_Count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_Count
    FROM Tickets
    WHERE Ticket_ID = p_ID;

    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Билет с ID=' || p_ID || ' не найден');
        RETURN;
    END IF;

    DELETE FROM Tickets WHERE Ticket_ID = p_ID;

    DBMS_OUTPUT.PUT_LINE('Удален билет ID=' || p_ID);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE AddReservations(p_AttractionID NUMBER, p_UserID NUMBER, p_DateReservation DATE) IS
    v_AgeLimit NUMBER;
    v_UserDateBirth DATE;
    v_IsActive NUMBER;
    v_UserAge NUMBER;
    v_TicketCount NUMBER;
BEGIN
    IF p_DateReservation < TRUNC(SYSDATE) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Дата бронирования не может быть в прошлом');
        RETURN;
    END IF;

    BEGIN
        SELECT DateBirth, IsActive INTO v_UserDateBirth, v_IsActive
        FROM Users WHERE User_ID = p_UserID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь не найден');
            RETURN;
    END;

    IF v_IsActive = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь заблокирован');
        RETURN;
    END IF;

    BEGIN
        SELECT AgeLimit INTO v_AgeLimit FROM Attractions WHERE Attraction_ID = p_AttractionID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аттракцион не найден');
            RETURN;
    END;

    v_UserAge := TRUNC(MONTHS_BETWEEN(SYSDATE, v_UserDateBirth)/12);
    IF v_UserAge < v_AgeLimit THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Пользователь не достиг возраста для аттракциона');
        RETURN;
    END IF;

    SELECT NVL(SUM(TotalCount),0) INTO v_TicketCount FROM Tickets WHERE Attraction_ID = p_AttractionID;
    IF v_TicketCount = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Нет доступных билетов');
        RETURN;
    END IF;

    INSERT INTO Reservations(Attraction_ID, User_ID, DateReservation)
    VALUES(p_AttractionID, p_UserID, p_DateReservation);

    DBMS_OUTPUT.PUT_LINE('Создана бронь для пользователя ID=' || p_UserID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE GetReservations IS
BEGIN
    FOR rec IN (SELECT * FROM Reservations) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.Reservation_ID || ', Аттракцион=' || rec.Attraction_ID || ', Пользователь=' || rec.User_ID || ', Дата=' || rec.DateReservation);
    END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE UpdateReservations(p_ID NUMBER, p_DateReservation DATE) IS
    v_Count NUMBER;
BEGIN
    IF p_DateReservation < TRUNC(SYSDATE) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Дата бронирования не может быть в прошлом');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count
    FROM Reservations
    WHERE Reservation_ID = p_ID;

    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Бронь с ID=' || p_ID || ' не найдена');
        RETURN;
    END IF;

    UPDATE Reservations 
    SET DateReservation = p_DateReservation 
    WHERE Reservation_ID = p_ID;

    DBMS_OUTPUT.PUT_LINE('Обновлена бронь ID=' || p_ID);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE DeleteReservations(p_ID NUMBER) IS
    v_Count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_Count
    FROM Reservations
    WHERE Reservation_ID = p_ID;

    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Бронь с ID=' || p_ID || ' не найдена');
        RETURN;
    END IF;

    DELETE FROM Reservations 
    WHERE Reservation_ID = p_ID;

    DBMS_OUTPUT.PUT_LINE('Удалена бронь ID=' || p_ID);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE AddFilters(p_NameFilter NCHAR, p_FilterType NCHAR, p_MinValue NUMBER, p_MaxValue NUMBER) IS
    v_ID NUMBER;
BEGIN
    IF p_MinValue < 0 OR p_MaxValue < 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: MinValue и MaxValue не могут быть отрицательными');
        RETURN;
    END IF;
    IF p_MinValue > p_MaxValue THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: MinValue не может быть больше MaxValue');
        RETURN;
    END IF;
    IF p_FilterType NOT IN ('Age','Price','Fear') THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Некорректный тип фильтра');
        RETURN;
    END IF;

    INSERT INTO Filters(NameFilter, FilterType, MinValue, MaxValue)
    VALUES(p_NameFilter, p_FilterType, p_MinValue, p_MaxValue)
    RETURNING Filter_ID INTO v_ID;

    DBMS_OUTPUT.PUT_LINE('Создан фильтр ID=' || v_ID);
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Фильтр с таким именем уже существует');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE GetFilters IS
BEGIN
    FOR rec IN (SELECT * FROM Filters) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.Filter_ID || ', ' || rec.NameFilter || ', ' || rec.FilterType || ', Min=' || rec.MinValue || ', Max=' || rec.MaxValue);
    END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE UpdateFilters(p_ID NUMBER, p_MinValue NUMBER, p_MaxValue NUMBER) IS
    v_Count NUMBER;
BEGIN
    IF p_MinValue < 0 OR p_MaxValue < 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: MinValue и MaxValue не могут быть отрицательными');
        RETURN;
    END IF;

    IF p_MinValue > p_MaxValue THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: MinValue не может быть больше MaxValue');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count
    FROM Filters
    WHERE Filter_ID = p_ID;

    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Фильтр с ID=' || p_ID || ' не найден');
        RETURN;
    END IF;

    UPDATE Filters
    SET MinValue = p_MinValue,
        MaxValue = p_MaxValue
    WHERE Filter_ID = p_ID;

    DBMS_OUTPUT.PUT_LINE('Обновлен фильтр ID=' || p_ID);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE DeleteFilters(p_ID NUMBER) IS
    v_Count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_Count
    FROM Filters
    WHERE Filter_ID = p_ID;

    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Фильтр с ID=' || p_ID || ' не найден');
        RETURN;
    END IF;

    DELETE FROM Filters
    WHERE Filter_ID = p_ID;

    DBMS_OUTPUT.PUT_LINE('Удален фильтр ID=' || p_ID);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE GetAttractionsSalesmans IS
BEGIN
    FOR rec IN (SELECT * FROM AttractionsSalesmans) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.AttractionSalesman_ID || ', Аттракцион=' || rec.Attraction_ID || ', Продавец=' || rec.Salesman_ID || ', Дата=' || rec.AssignedDate);
    END LOOP;
END;
/
CREATE OR REPLACE PROCEDURE AddAttractionsSalesmans(p_AttractionID NUMBER, p_SalesmanID NUMBER, p_AssignedDate DATE) IS
    v_ID NUMBER;
    v_Count NUMBER;
BEGIN
    IF p_AssignedDate > TRUNC(SYSDATE) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Дата назначения не может быть в будущем');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count FROM Attractions WHERE Attraction_ID = p_AttractionID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аттракцион не найден');
        RETURN;
    END IF;

    IF p_SalesmanID IS NOT NULL THEN
        SELECT COUNT(*) INTO v_Count FROM Salesmans WHERE Salesman_ID = p_SalesmanID;
        IF v_Count = 0 THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец не найден');
            RETURN;
        END IF;
    END IF;

    SELECT COUNT(*) INTO v_Count 
    FROM AttractionsSalesmans 
    WHERE Attraction_ID = p_AttractionID AND Salesman_ID = p_SalesmanID;
    IF v_Count > 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Назначение уже существует');
        RETURN;
    END IF;

    INSERT INTO AttractionsSalesmans(Attraction_ID, Salesman_ID, AssignedDate)
    VALUES(p_AttractionID, p_SalesmanID, p_AssignedDate)
    RETURNING AttractionSalesman_ID INTO v_ID;

    DBMS_OUTPUT.PUT_LINE('Назначение создано ID=' || v_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE UpdateAttractionsSalesmans(p_ID NUMBER, p_SalesmanID NUMBER) IS
    v_Count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_Count FROM AttractionsSalesmans WHERE AttractionSalesman_ID = p_ID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Назначение с ID=' || p_ID || ' не найдено');
        RETURN;
    END IF;

    IF p_SalesmanID IS NOT NULL THEN
        SELECT COUNT(*) INTO v_Count FROM Salesmans WHERE Salesman_ID = p_SalesmanID;
        IF v_Count = 0 THEN
            DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец не найден');
            RETURN;
        END IF;
    END IF;

    UPDATE AttractionsSalesmans SET Salesman_ID = p_SalesmanID WHERE AttractionSalesman_ID = p_ID;
    DBMS_OUTPUT.PUT_LINE('Обновлено назначение ID=' || p_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE DeleteAttractionsSalesmans(p_ID NUMBER) IS
    v_Count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_Count FROM AttractionsSalesmans WHERE AttractionSalesman_ID = p_ID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Назначение с ID=' || p_ID || ' не найдено');
        RETURN;
    END IF;

    DELETE FROM AttractionsSalesmans WHERE AttractionSalesman_ID = p_ID;
    DBMS_OUTPUT.PUT_LINE('Удалено назначение ID=' || p_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE AddAnalyticsSalesman(
    p_SalesmanID NUMBER, 
    p_BestSellingAttractionID NUMBER, 
    p_FilterID NUMBER, 
    p_PeriodStart DATE, 
    p_PeriodEnd DATE, 
    p_TotalTicketsSold NUMBER, 
    p_TotalRevenue NUMBER
) IS
    v_ID NUMBER;
    v_Count NUMBER;
BEGIN
    IF p_PeriodEnd < p_PeriodStart THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Дата окончания периода меньше даты начала');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count FROM Salesmans WHERE Salesman_ID = p_SalesmanID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Продавец не найден');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count FROM Attractions WHERE Attraction_ID = p_BestSellingAttractionID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аттракцион не найден');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count FROM Filters WHERE Filter_ID = p_FilterID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Фильтр не найден');
        RETURN;
    END IF;

    IF p_TotalTicketsSold < 0 OR p_TotalRevenue < 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Количество проданных билетов и доход не могут быть отрицательными');
        RETURN;
    END IF;

    INSERT INTO AnalyticsSalesman(Salesman_ID, BestSellingAttraction_ID, FilterID, PeriodStart, PeriodEnd, TotalTicketsSold, TotalRevenue)
    VALUES(p_SalesmanID, p_BestSellingAttractionID, p_FilterID, p_PeriodStart, p_PeriodEnd, p_TotalTicketsSold, p_TotalRevenue)
    RETURNING AS_ID INTO v_ID;

    DBMS_OUTPUT.PUT_LINE('Добавлена аналитика продавца ID=' || v_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE GetAnalyticsSalesman IS
BEGIN
    FOR rec IN (SELECT * FROM AnalyticsSalesman) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.AS_ID || ', Продавец=' || rec.Salesman_ID || ', Аттракцион=' || rec.BestSellingAttraction_ID || ', Фильтр=' || rec.FilterID || ', Период=' || rec.PeriodStart || ' - ' || rec.PeriodEnd || ', Продано=' || rec.TotalTicketsSold || ', Доход=' || rec.TotalRevenue);
    END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE UpdateAnalyticsSalesman(p_ID NUMBER, p_TotalTicketsSold NUMBER, p_TotalRevenue NUMBER) IS
BEGIN
    IF p_TotalTicketsSold < 0 OR p_TotalRevenue < 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Количество проданных билетов и доход не могут быть отрицательными');
        RETURN;
    END IF;

    UPDATE AnalyticsSalesman SET TotalTicketsSold = p_TotalTicketsSold, TotalRevenue = p_TotalRevenue WHERE AS_ID = p_ID;
    DBMS_OUTPUT.PUT_LINE('Обновлена аналитика продавца ID=' || p_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/



CREATE OR REPLACE PROCEDURE AddAnalyticsAdmin(
    p_BestSellingAttractionID NUMBER, 
    p_FilterID NUMBER, 
    p_PeriodStart DATE, 
    p_PeriodEnd DATE, 
    p_TotalTicketsSold NUMBER, 
    p_TotalRevenue NUMBER
) IS
    v_ID NUMBER;
    v_Count NUMBER;
BEGIN
    IF p_PeriodEnd < p_PeriodStart THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Дата окончания периода меньше даты начала');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count FROM Attractions WHERE Attraction_ID = p_BestSellingAttractionID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аттракцион не найден');
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_Count FROM Filters WHERE Filter_ID = p_FilterID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Фильтр не найден');
        RETURN;
    END IF;

    IF p_TotalTicketsSold < 0 OR p_TotalRevenue < 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Количество проданных билетов и доход не могут быть отрицательными');
        RETURN;
    END IF;

    INSERT INTO AnalyticsAdmin(BestSellingAttraction_ID, Filter_ID, PeriodStart, PeriodEnd, TotalTicketsSold, TotalRevenue)
    VALUES(p_BestSellingAttractionID, p_FilterID, p_PeriodStart, p_PeriodEnd, p_TotalTicketsSold, p_TotalRevenue)
    RETURNING AD_ID INTO v_ID;

    DBMS_OUTPUT.PUT_LINE('Добавлена аналитика админа ID=' || v_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE GetAnalyticsAdmin IS
BEGIN
    FOR rec IN (SELECT * FROM AnalyticsAdmin) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.AD_ID || ', Аттракцион=' || rec.BestSellingAttraction_ID || ', Фильтр=' || rec.Filter_ID || ', Период=' || rec.PeriodStart || ' - ' || rec.PeriodEnd || ', Продано=' || rec.TotalTicketsSold || ', Доход=' || rec.TotalRevenue);
    END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE UpdateAnalyticsAdmin(p_ID NUMBER, p_TotalTicketsSold NUMBER, p_TotalRevenue NUMBER) IS
BEGIN
    IF p_TotalTicketsSold < 0 OR p_TotalRevenue < 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Количество проданных билетов и доход не могут быть отрицательными');
        RETURN;
    END IF;

    UPDATE AnalyticsAdmin SET TotalTicketsSold = p_TotalTicketsSold, TotalRevenue = p_TotalRevenue WHERE AD_ID = p_ID;
    DBMS_OUTPUT.PUT_LINE('Обновлена аналитика админа ID=' || p_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE DeleteAnalyticsSalesman(p_ID NUMBER) IS
    v_Count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_Count FROM AnalyticsSalesman WHERE AS_ID = p_ID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аналитика продавца с ID=' || p_ID || ' не найдена');
        RETURN;
    END IF;

    DELETE FROM AnalyticsSalesman WHERE AS_ID = p_ID;
    DBMS_OUTPUT.PUT_LINE('Удалена аналитика продавца ID=' || p_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/

CREATE OR REPLACE PROCEDURE DeleteAnalyticsAdmin(p_ID NUMBER) IS
    v_Count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_Count FROM AnalyticsAdmin WHERE AD_ID = p_ID;
    IF v_Count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Аналитика админа с ID=' || p_ID || ' не найдена');
        RETURN;
    END IF;

    DELETE FROM AnalyticsAdmin WHERE AD_ID = p_ID;
    DBMS_OUTPUT.PUT_LINE('Удалена аналитика админа ID=' || p_ID);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: ' || SQLERRM);
END;
/


CREATE OR REPLACE PROCEDURE GenerateAdminAnalytics(
    p_PeriodStart IN DATE DEFAULT NULL,
    p_PeriodEnd   IN DATE DEFAULT NULL,
    p_FilterID    IN NUMBER DEFAULT NULL
) AS
    v_StartDate DATE;
    v_EndDate   DATE;
    v_BestAttraction_ID NUMBER;
    v_TotalTickets NUMBER := 0;
    v_TotalRevenue NUMBER := 0;

    v_FilterType NCHAR(50);
    v_MinValue   NUMBER;
    v_MaxValue   NUMBER;
BEGIN
    v_StartDate := NVL(p_PeriodStart, TRUNC(SYSDATE,'MM'));
    v_EndDate   := NVL(p_PeriodEnd, TRUNC(SYSDATE));

    IF v_StartDate > v_EndDate THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Начало периода позже конца'); 
        RETURN;
    END IF;

    -- Получаем параметры фильтра
    IF p_FilterID IS NOT NULL THEN
        SELECT FilterType, MinValue, MaxValue
        INTO v_FilterType, v_MinValue, v_MaxValue
        FROM Filters
        WHERE Filter_ID = p_FilterID;
    END IF;

    -- Общие продажи и выручка с учётом фильтра
    SELECT NVL(COUNT(*),0), NVL(SUM(t.Price),0)
    INTO v_TotalTickets, v_TotalRevenue
    FROM TicketsSales ts
    JOIN Tickets t ON ts.Ticket_ID = t.Ticket_ID
    JOIN Reservations r ON ts.Reservation_ID = r.Reservation_ID
    JOIN Attractions a ON t.Attraction_ID = a.Attraction_ID
    WHERE r.DateReservation >= v_StartDate
      AND r.DateReservation < v_EndDate + 1
      AND (
            p_FilterID IS NULL OR
            (v_FilterType = 'Price' AND t.Price BETWEEN v_MinValue AND v_MaxValue) OR
            (v_FilterType = 'Fear' AND a.FearLevel BETWEEN v_MinValue AND v_MaxValue) OR
            (v_FilterType = 'Age' AND a.AgeLimit BETWEEN v_MinValue AND v_MaxValue)
          );

    -- Лучший аттракцион
    BEGIN
        SELECT Attraction_ID INTO v_BestAttraction_ID
        FROM (
            SELECT r.Attraction_ID, COUNT(*) AS cnt
            FROM TicketsSales ts
            JOIN Tickets t ON ts.Ticket_ID = t.Ticket_ID
            JOIN Reservations r ON ts.Reservation_ID = r.Reservation_ID
            JOIN Attractions a ON t.Attraction_ID = a.Attraction_ID
            WHERE r.DateReservation >= v_StartDate
              AND r.DateReservation < v_EndDate + 1
              AND (
                    p_FilterID IS NULL OR
                    (v_FilterType = 'Price' AND t.Price BETWEEN v_MinValue AND v_MaxValue) OR
                    (v_FilterType = 'Fear' AND a.FearLevel BETWEEN v_MinValue AND v_MaxValue) OR
                    (v_FilterType = 'Age' AND a.AgeLimit BETWEEN v_MinValue AND v_MaxValue)
                  )
            GROUP BY r.Attraction_ID
            ORDER BY cnt DESC
        ) WHERE ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN v_BestAttraction_ID := NULL;
    END;

    -- Вывод результатов
    DBMS_OUTPUT.PUT_LINE('=== Результаты аналитики за период ' || TO_CHAR(v_StartDate,'DD.MM.YYYY') || ' - ' || TO_CHAR(v_EndDate,'DD.MM.YYYY') || ' ===');
    DBMS_OUTPUT.PUT_LINE('Общее количество проданных билетов: ' || v_TotalTickets);
    DBMS_OUTPUT.PUT_LINE('Общая выручка: ' || v_TotalRevenue);
    IF v_BestAttraction_ID IS NOT NULL THEN
        DBMS_OUTPUT.PUT_LINE('Самый продаваемый аттракцион ID: ' || v_BestAttraction_ID);
    ELSE
        DBMS_OUTPUT.PUT_LINE('Нет данных о продажах аттракционов за период');
    END IF;
END GenerateAdminAnalytics;
/


CREATE OR REPLACE PROCEDURE PROC_SearchUsers(
    p_NamePattern IN NVARCHAR2 DEFAULT NULL,
    p_MinAge IN NUMBER DEFAULT NULL,
    p_MaxAge IN NUMBER DEFAULT NULL,
    p_IsActive IN NUMBER DEFAULT NULL
) AS
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== Результаты поиска пользователей ===');
    FOR rec IN (
        SELECT u.User_ID,u.Fullname,u.Balance,u.DateBirth,TRUNC(MONTHS_BETWEEN(SYSDATE,u.DateBirth)/12) AS Age,u.IsActive,
               COUNT(DISTINCT r.Reservation_ID) AS ReservationCount
        FROM Users u
        LEFT JOIN Reservations r ON u.User_ID=r.User_ID
        WHERE (p_NamePattern IS NULL OR UPPER(u.Fullname) LIKE UPPER('%'||p_NamePattern||'%'))
          AND (p_MinAge IS NULL OR TRUNC(MONTHS_BETWEEN(SYSDATE,u.DateBirth)/12)>=p_MinAge)
          AND (p_MaxAge IS NULL OR TRUNC(MONTHS_BETWEEN(SYSDATE,u.DateBirth)/12)<=p_MaxAge)
          AND (p_IsActive IS NULL OR u.IsActive=p_IsActive)
        GROUP BY u.User_ID,u.Fullname,u.Balance,u.DateBirth,u.IsActive
    ) LOOP
        DBMS_OUTPUT.PUT_LINE('ID: ' || rec.User_ID || ', Имя: ' || rec.Fullname || ', Баланс: ' || rec.Balance || ', Возраст: ' || rec.Age || ', Активность: ' || rec.IsActive || ', Количество броней: ' || rec.ReservationCount);
    END LOOP;
END PROC_SearchUsers;
/

CREATE OR REPLACE PROCEDURE PROC_SearchSalesmans(
    p_NamePattern IN NVARCHAR2 DEFAULT NULL,
    p_IsActive IN NUMBER DEFAULT NULL
) AS
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== Результаты поиска продавцов ===');
    FOR rec IN (
        SELECT s.Salesman_ID,s.Fullname,s.HireDate,s.IsActive,
               COUNT(DISTINCT asa.Attraction_ID) AS AssignedAttractions,
               COUNT(ts.TicketSales_ID) AS TotalSales
        FROM Salesmans s
        LEFT JOIN AttractionsSalesmans asa ON s.Salesman_ID=asa.Salesman_ID
        LEFT JOIN TicketsSales ts ON s.Salesman_ID=ts.Salesman_ID
        WHERE (p_NamePattern IS NULL OR UPPER(s.Fullname) LIKE UPPER('%'||p_NamePattern||'%'))
          AND (p_IsActive IS NULL OR s.IsActive=p_IsActive)
        GROUP BY s.Salesman_ID,s.Fullname,s.HireDate,s.IsActive
    ) LOOP
        DBMS_OUTPUT.PUT_LINE('ID: ' || rec.Salesman_ID || ', Имя: ' || rec.Fullname || ', Дата найма: ' || rec.HireDate || ', Активность: ' || rec.IsActive || ', Назначено аттракционов: ' || rec.AssignedAttractions || ', Продано билетов: ' || rec.TotalSales);
    END LOOP;
END PROC_SearchSalesmans;
/


CREATE OR REPLACE PROCEDURE PROC_SearchAttractions(
    p_NamePattern IN NVARCHAR2 DEFAULT NULL,
    p_Category_ID IN NUMBER DEFAULT NULL,
    p_MinPrice IN NUMBER DEFAULT NULL,
    p_MaxPrice IN NUMBER DEFAULT NULL,
    p_MinAgeLimit IN NUMBER DEFAULT NULL,
    p_MaxAgeLimit IN NUMBER DEFAULT NULL,
    p_MinFearLevel IN NUMBER DEFAULT NULL,
    p_MaxFearLevel IN NUMBER DEFAULT NULL
) AS
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== Результаты поиска аттракционов ===');
    FOR rec IN (
        SELECT a.Attraction_ID,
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
        JOIN AttractionsCategory ac ON a.Category_ID=ac.Category_ID
        LEFT JOIN Tickets t ON a.Attraction_ID=t.Attraction_ID
        WHERE (p_NamePattern IS NULL OR UPPER(a.NameAttraction) LIKE UPPER('%'||p_NamePattern||'%'))
          AND (p_Category_ID IS NULL OR a.Category_ID=p_Category_ID)
          AND (p_MinAgeLimit IS NULL OR a.AgeLimit>=p_MinAgeLimit)
          AND (p_MaxAgeLimit IS NULL OR a.AgeLimit<=p_MaxAgeLimit)
          AND (p_MinFearLevel IS NULL OR a.FearLevel>=p_MinFearLevel)
          AND (p_MaxFearLevel IS NULL OR a.FearLevel<=p_MaxFearLevel)
        GROUP BY a.Attraction_ID,a.NameAttraction,a.AgeLimit,a.FearLevel,a.PopularityScore,ac.Category_ID,ac.NameCategory
        HAVING (p_MinPrice IS NULL OR MIN(t.Price)>=p_MinPrice)
           AND (p_MaxPrice IS NULL OR MAX(t.Price)<=p_MaxPrice)
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(
            'ID: ' || rec.Attraction_ID ||
            ', Название: ' || rec.NameAttraction ||
            ', Возраст: ' || rec.AgeLimit ||
            ', Страх: ' || rec.FearLevel ||
            ', Популярность: ' || rec.PopularityScore ||
            ', Категория: ' || rec.NameCategory ||
            ', Мин цена: ' || rec.MinPrice ||
            ', Макс цена: ' || rec.MaxPrice ||
            ', Средняя цена: ' || rec.AvgPrice ||
            ', Доступные билеты: ' || rec.AvailableTickets
        );
    END LOOP;
END PROC_SearchAttractions;
/

CREATE OR REPLACE PROCEDURE PROC_SearchUsers(
    p_NamePattern IN NVARCHAR2 DEFAULT NULL,
    p_MinAge IN NUMBER DEFAULT NULL,
    p_MaxAge IN NUMBER DEFAULT NULL,
    p_IsActive IN NUMBER DEFAULT NULL
) AS
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== Результаты поиска пользователей ===');
    FOR rec IN (
        SELECT u.User_ID,
               u.Fullname,
               u.Balance,
               u.DateBirth,
               TRUNC(MONTHS_BETWEEN(SYSDATE,u.DateBirth)/12) AS Age,
               u.IsActive,
               COUNT(DISTINCT r.Reservation_ID) AS ReservationCount
        FROM Users u
        LEFT JOIN Reservations r ON u.User_ID=r.User_ID
        WHERE (p_NamePattern IS NULL OR UPPER(u.Fullname) LIKE UPPER('%'||p_NamePattern||'%'))
          AND (p_MinAge IS NULL OR TRUNC(MONTHS_BETWEEN(SYSDATE,u.DateBirth)/12)>=p_MinAge)
          AND (p_MaxAge IS NULL OR TRUNC(MONTHS_BETWEEN(SYSDATE,u.DateBirth)/12)<=p_MaxAge)
          AND (p_IsActive IS NULL OR u.IsActive=p_IsActive)
        GROUP BY u.User_ID,u.Fullname,u.Balance,u.DateBirth,u.IsActive
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(
            'ID: ' || rec.User_ID ||
            ', Имя: ' || rec.Fullname ||
            ', Баланс: ' || rec.Balance ||
            ', Возраст: ' || rec.Age ||
            ', Активность: ' || rec.IsActive ||
            ', Кол-во броней: ' || rec.ReservationCount
        );
    END LOOP;
END PROC_SearchUsers;
/

CREATE OR REPLACE PROCEDURE GetTicketsSales IS
BEGIN
    FOR rec IN (SELECT * FROM TicketsSales) LOOP
        DBMS_OUTPUT.PUT_LINE(
            'ID: ' || rec.TicketSales_ID ||
            ', Бронь: ' || rec.Reservation_ID ||
            ', Билет: ' || rec.Ticket_ID ||
            ', Продавец: ' || rec.Salesman_ID
        );
    END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE FilterUsers(
    p_MinAge IN NUMBER DEFAULT NULL,
    p_MaxAge IN NUMBER DEFAULT NULL,
    p_NamePattern IN NVARCHAR2 DEFAULT NULL,
    p_MinTotalTickets IN NUMBER DEFAULT NULL,
    p_MaxTotalTickets IN NUMBER DEFAULT NULL,
    p_MinUsedTickets IN NUMBER DEFAULT NULL,
    p_MaxUsedTickets IN NUMBER DEFAULT NULL,
    p_IsActive IN NUMBER DEFAULT NULL
) AS
BEGIN
    IF p_MinAge IS NOT NULL AND p_MaxAge IS NOT NULL AND p_MinAge > p_MaxAge THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Минимальный возраст больше максимального');
        RETURN;
    END IF;

    IF p_IsActive IS NOT NULL AND p_IsActive NOT IN (0,1) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Некорректное значение флага активности');
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('=== Результаты фильтрации пользователей ===');
    FOR rec IN (
        SELECT u.User_ID,u.Fullname,u.Balance,u.DateBirth,TRUNC(MONTHS_BETWEEN(SYSDATE,u.DateBirth)/12) AS Age,u.IsActive,
               COUNT(DISTINCT r.Reservation_ID) AS TotalReservations, COUNT(ts.TicketSales_ID) AS UsedTickets, NVL(SUM(t.Price),0) AS TotalSpent
        FROM Users u
        LEFT JOIN Reservations r ON u.User_ID=r.User_ID
        LEFT JOIN TicketsSales ts ON r.Reservation_ID=ts.Reservation_ID
        LEFT JOIN Tickets t ON ts.Ticket_ID=t.Ticket_ID
        WHERE (p_MinAge IS NULL OR TRUNC(MONTHS_BETWEEN(SYSDATE,u.DateBirth)/12)>=p_MinAge)
          AND (p_MaxAge IS NULL OR TRUNC(MONTHS_BETWEEN(SYSDATE,u.DateBirth)/12)<=p_MaxAge)
          AND (p_NamePattern IS NULL OR UPPER(u.Fullname) LIKE UPPER('%'||p_NamePattern||'%'))
          AND (p_IsActive IS NULL OR u.IsActive=p_IsActive)
        GROUP BY u.User_ID,u.Fullname,u.Balance,u.DateBirth,u.IsActive
        HAVING (p_MinTotalTickets IS NULL OR COUNT(DISTINCT r.Reservation_ID)>=p_MinTotalTickets)
           AND (p_MaxTotalTickets IS NULL OR COUNT(DISTINCT r.Reservation_ID)<=p_MaxTotalTickets)
           AND (p_MinUsedTickets IS NULL OR COUNT(ts.TicketSales_ID)>=p_MinUsedTickets)
           AND (p_MaxUsedTickets IS NULL OR COUNT(ts.TicketSales_ID)<=p_MaxUsedTickets)
    ) LOOP
        DBMS_OUTPUT.PUT_LINE('ID: ' || rec.User_ID || ', Имя: ' || rec.Fullname || ', Баланс: ' || rec.Balance || ', Возраст: ' || rec.Age || ', Активность: ' || rec.IsActive || ', Всего броней: ' || rec.TotalReservations || ', Использовано билетов: ' || rec.UsedTickets || ', Потрачено: ' || rec.TotalSpent);
    END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE FilterSalesmans(
    p_NamePattern IN NVARCHAR2 DEFAULT NULL,
    p_MinTotalSales IN NUMBER DEFAULT NULL,
    p_MaxTotalSales IN NUMBER DEFAULT NULL,
    p_MinTicketsSold IN NUMBER DEFAULT NULL,
    p_MaxTicketsSold IN NUMBER DEFAULT NULL,
    p_IsActive IN NUMBER DEFAULT NULL
) AS
BEGIN
    IF p_MinTotalSales IS NOT NULL AND p_MaxTotalSales IS NOT NULL AND p_MinTotalSales > p_MaxTotalSales THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Минимальные продажи больше максимальных');
        RETURN;
    END IF;

    IF p_MinTicketsSold IS NOT NULL AND p_MaxTicketsSold IS NOT NULL AND p_MinTicketsSold > p_MaxTicketsSold THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Минимальное количество билетов больше максимального');
        RETURN;
    END IF;

    IF p_IsActive IS NOT NULL AND p_IsActive NOT IN (0,1) THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Некорректное значение флага активности');
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('=== Результаты фильтрации продавцов ===');
    FOR rec IN (
        SELECT s.Salesman_ID,s.Fullname,s.HireDate,s.IsActive,
               COUNT(ts.TicketSales_ID) AS TicketsSold,
               NVL(SUM(t.Price),0) AS TotalSales,
               COUNT(DISTINCT asa.Attraction_ID) AS AssignedAttractions
        FROM Salesmans s
        LEFT JOIN TicketsSales ts ON s.Salesman_ID=ts.Salesman_ID
        LEFT JOIN Tickets t ON ts.Ticket_ID=t.Ticket_ID
        LEFT JOIN AttractionsSalesmans asa ON s.Salesman_ID=asa.Salesman_ID
        WHERE (p_NamePattern IS NULL OR UPPER(s.Fullname) LIKE UPPER('%'||p_NamePattern||'%'))
          AND (p_IsActive IS NULL OR s.IsActive=p_IsActive)
        GROUP BY s.Salesman_ID,s.Fullname,s.HireDate,s.IsActive
        HAVING (p_MinTotalSales IS NULL OR NVL(SUM(t.Price),0)>=p_MinTotalSales)
           AND (p_MaxTotalSales IS NULL OR NVL(SUM(t.Price),0)<=p_MaxTotalSales)
           AND (p_MinTicketsSold IS NULL OR COUNT(ts.TicketSales_ID)>=p_MinTicketsSold)
           AND (p_MaxTicketsSold IS NULL OR COUNT(ts.TicketSales_ID)<=p_MaxTicketsSold)
    ) LOOP
        DBMS_OUTPUT.PUT_LINE('ID: ' || rec.Salesman_ID || ', Имя: ' || rec.Fullname || ', Дата найма: ' || rec.HireDate || ', Активность: ' || rec.IsActive || ', Продано билетов: ' || rec.TicketsSold || ', Сумма продаж: ' || rec.TotalSales || ', Назначено аттракционов: ' || rec.AssignedAttractions);
    END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE PROC_FilterAttractions_DBMS (
    p_NamePattern      IN VARCHAR2 DEFAULT NULL,
    p_CategoryID       IN NUMBER   DEFAULT NULL,
    p_MinPrice         IN NUMBER   DEFAULT NULL,
    p_MaxPrice         IN NUMBER   DEFAULT NULL,
    p_MinAgeLimit      IN NUMBER   DEFAULT NULL,
    p_MaxAgeLimit      IN NUMBER   DEFAULT NULL,
    p_MinFearLevel     IN NUMBER   DEFAULT NULL,
    p_MaxFearLevel     IN NUMBER   DEFAULT NULL,
    p_MinPopularity    IN NUMBER   DEFAULT NULL,
    p_MaxPopularity    IN NUMBER   DEFAULT NULL,
    p_MinRevenue       IN NUMBER   DEFAULT NULL,
    p_MaxRevenue       IN NUMBER   DEFAULT NULL
)
AS
    v_count INTEGER := 0;
BEGIN
    IF p_MinPrice IS NOT NULL AND p_MaxPrice IS NOT NULL AND p_MinPrice > p_MaxPrice THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Минимальная цена больше максимальной');
        RETURN;
    END IF;

    IF p_MinAgeLimit IS NOT NULL AND p_MaxAgeLimit IS NOT NULL AND p_MinAgeLimit > p_MaxAgeLimit THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Минимальный возраст больше максимального');
        RETURN;
    END IF;

    IF p_MinFearLevel IS NOT NULL AND p_MaxFearLevel IS NOT NULL AND p_MinFearLevel > p_MaxFearLevel THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Минимальный уровень страха больше максимального');
        RETURN;
    END IF;

    IF p_MinPopularity IS NOT NULL AND p_MaxPopularity IS NOT NULL AND p_MinPopularity > p_MaxPopularity THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Минимальная популярность больше максимальной');
        RETURN;
    END IF;

    IF p_MinRevenue IS NOT NULL AND p_MaxRevenue IS NOT NULL AND p_MinRevenue > p_MaxRevenue THEN
        DBMS_OUTPUT.PUT_LINE('ОШИБКА: Минимальная выручка больше максимальной');
        RETURN;
    END IF;

    DBMS_OUTPUT.PUT_LINE('=== Результаты фильтрации аттракционов ===');

    FOR rec IN (
        SELECT 
            a.Attraction_ID,
            a.NameAttraction,
            a.AgeLimit,
            a.FearLevel,
            a.Category_ID,
            ac.NameCategory,
            a.PopularityScore,
            MIN(t.Price) AS MinTicketPrice,
            NVL(SUM(t.Price),0) AS TotalRevenue
        FROM Attractions a
        LEFT JOIN AttractionsCategory ac ON ac.Category_ID = a.Category_ID
        LEFT JOIN Tickets t ON t.Attraction_ID = a.Attraction_ID
        LEFT JOIN TicketsSales ts ON ts.Ticket_ID = t.Ticket_ID
        WHERE (p_NamePattern IS NULL OR LOWER(a.NameAttraction) LIKE LOWER('%' || p_NamePattern || '%'))
          AND (p_CategoryID IS NULL OR a.Category_ID = p_CategoryID)
          AND (p_MinAgeLimit IS NULL OR a.AgeLimit >= p_MinAgeLimit)
          AND (p_MaxAgeLimit IS NULL OR a.AgeLimit <= p_MaxAgeLimit)
          AND (p_MinFearLevel IS NULL OR a.FearLevel >= p_MinFearLevel)
          AND (p_MaxFearLevel IS NULL OR a.FearLevel <= p_MaxFearLevel)
          AND (p_MinPrice IS NULL OR t.Price >= p_MinPrice)
          AND (p_MaxPrice IS NULL OR t.Price <= p_MaxPrice)
          AND (p_MinPopularity IS NULL OR a.PopularityScore >= p_MinPopularity)
          AND (p_MaxPopularity IS NULL OR a.PopularityScore <= p_MaxPopularity)
        GROUP BY a.Attraction_ID, a.NameAttraction, a.AgeLimit, a.FearLevel,
                 a.Category_ID, ac.NameCategory, a.PopularityScore
        HAVING (p_MinRevenue IS NULL OR NVL(SUM(t.Price),0) >= p_MinRevenue)
           AND (p_MaxRevenue IS NULL OR NVL(SUM(t.Price),0) <= p_MaxRevenue)
        ORDER BY a.NameAttraction
    )
    LOOP
        v_count := v_count + 1;
        DBMS_OUTPUT.PUT_LINE(
            'ID: ' || rec.Attraction_ID ||
            ' | Название: ' || rec.NameAttraction ||
            ' | Категория: ' || rec.NameCategory ||
            ' | Возраст: ' || rec.AgeLimit ||
            ' | Страх: ' || rec.FearLevel ||
            ' | Цена: ' || NVL(rec.MinTicketPrice,0) ||
            ' | Популярность: ' || rec.PopularityScore ||
            ' | Выручка: ' || rec.TotalRevenue
        );
    END LOOP;

    IF v_count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('НЕТ совпадений по заданным критериям.');
    END IF;
END;
/

