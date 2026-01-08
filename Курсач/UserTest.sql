
-- ==============================
--AddUser
--(Fullname, DateBirth, Password_Hash)
-- ==============================

-- Дата рождения в будущем
BEGIN
    AddUser('Future User', TRUNC(SYSDATE) + 1, '123');
END; 
/

-- Пустое имя
BEGIN
    AddUser(NULL, DATE '2000-01-01', '123');
END; 
/

-- Пустой пароль
BEGIN
    AddUser('No Password', DATE '2000-01-01', NULL);
END; 
/

-- Корректный тест
BEGIN
    AddUser('Normal User', DATE '1999-05-10', '123');
END; 
/

-- ==============================
-- UpdateUserUsers 
--(UserId, Fullname, DateBirth NULL, Password NULL)
-- ==============================

-- Несуществующий пользователь
BEGIN
    UpdateUserUsers(999, N'Неизвестный Пользователь');
END;
/

-- Попытка установить дату рождения в будущем
BEGIN
    UpdateUserUsers(1, N'Иванов Иван', TRUNC(SYSDATE) + 10);
END;
/

-- Обновление только имени
BEGIN
    UpdateUserUsers(1, N'Иванов Иван Петрович');
END;
/

-- Обновление имени и даты рождения
BEGIN
    UpdateUserUsers(2, N'Петров Алексей Сергеевич', TO_DATE('1990-05-15','YYYY-MM-DD'));
END;
/

-- Обновление имени и пароля
BEGIN
    UpdateUserUsers(3, N'Сидорова Мария', NULL, 'newpassword123');
END;
/

-- Полное обновление (имя, дата рождения, пароль)
BEGIN
    UpdateUserUsers(1, N'Кузнецов Дмитрий', TO_DATE('1985-11-20','YYYY-MM-DD'), 'securepass456');
END;
/


-- ==============================
-- CreateReservation
-- (UserId, AttractionId, DateReservation)
-- ==============================

-- Тест на существование пользователя
BEGIN
    CreateReservation(1, 1, TRUNC(SYSDATE) + 7);
END;
/

-- Тест на существование аттракциона
BEGIN
    CreateReservation(1, 20, TRUNC(SYSDATE) + 7);
END;
/

-- Тест на прошлую дату
BEGIN
    CreateReservation(1, 1, TRUNC(SYSDATE) - 7);
END;
/

-- Тест на возрастное ограничение
BEGIN
    CreateReservation(6, 1, TRUNC(SYSDATE) + 14);
END;
/

-- Корректный тест
BEGIN
    CreateReservation(1, 1, TRUNC(SYSDATE) + 7);
END;
/

-- ==============================
-- CancelReservation
-- (ReservationId, UserId)
-- ==============================

-- Тест на несуществующую регистрацию
BEGIN
    CancelReservation(50, 1);
END;
/

-- Тест на несуществующего пользователя
BEGIN
    CancelReservation(29, 15);
END;
/

-- Тест на отмену чужой регистрации
BEGIN
    CancelReservation(1, 4);
END;
/

-- Корректный тест
BEGIN
    CancelReservation(19, 2);
END;
/

-- ==============================
-- UpdateReservation
-- (ReservationId, UserId, DateReservation(CAN NULL), AttractionId (CAN NULL))
-- ==============================

-- Тест на несуществующую регистрацию
BEGIN
    UpdateReservation(60, 1);
END;
/

-- Тест на несуществующего пользователя
BEGIN
    UpdateReservation(21, 60);
END;
/

-- Тест на изменение чужой регистрации
BEGIN
    UpdateReservation(19, 4);
END;
/

-- Тест на прошлую дату
BEGIN
    UpdateReservation(1, 1, TRUNC(SYSDATE) - 1);
END;
/

-- Тест на несуществующий аттракцион
BEGIN
    UpdateReservation(1, 1, NULL, 1000);
END;
/

-- Тест на корректную дату
BEGIN
    UpdateReservation(1, 1, TRUNC(SYSDATE) + 1);
END;
/

-- Тест на корректный аттракцион
BEGIN
    UpdateReservation(1, 1, NULL, 10);
END;
/

-- Тест общий (дата + аттракцион)
BEGIN
    UpdateReservation(5, 1, TRUNC(SYSDATE) + 10, 11);
END;
/

-- ==============================
-- ViewMyReservations
-- (UserId)
-- ==============================

-- Тест на несуществующего пользователя
BEGIN
    ViewMyReservations(100);
END;
/

-- Корректный тест
BEGIN
    ViewMyReservations(1);
END;
/

-- ==============================
-- FilterAttractions
-- (MinPrice, MaxPrice, MinAge, MaxAge, MinFearLevel, MaxFearLevel, CategoryId, NameAttractions)
-- ==============================

-- Полный тест
BEGIN
    FilterAttractions(680, 1200, 14, 21, 3, 10, 1, NULL);
END;
/

-- ==============================
-- ViewAllAttractions
-- ==============================

-- Тест отображения всех аттракционов
BEGIN
    ViewAllAttractions();
END;
/

-- ==============================
-- TopUpBalance
-- (UserId, Amount)
-- ==============================

-- Пополнение баланса несуществующего пользователя
BEGIN
    TopUpBalance(9999, 100);
END;
/

-- Пополнение отрицательной суммы
BEGIN
    TopUpBalance(1, -50);
END;
/

-- Корректное пополнение
BEGIN
    TopUpBalance(1, 100);
END;
/
