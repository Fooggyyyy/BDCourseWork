--AddUser
--(Fullname, DateBirth, Password_Hash)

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


--UpdateUser
--(UserID, Fullname, Balance, DateBirth NULL, Password NULL)

-- Отрицательный баланс
BEGIN
    UpdateUser(1, 'Bad Balance', -100);
END; 
/

-- Несуществующий пользователь
BEGIN
    UpdateUser(9999, 'Ghost', 100);
END; 
/

-- Корректный тест
BEGIN
    UpdateUser(1, 'Updated User', 500, DATE '1995-05-10', '123');
END; 
/

--GetUsers
--()
BEGIN
    GetUsers;
END; 
/

--BlockUser
--(UserID)

-- Несуществующий пользователь
BEGIN
    BlockUser(9999);
END; 
/

-- Корректный тест
BEGIN
    BlockUser(5);
END; 
/


--UnblockUser
--(UserID)

-- Несуществующий пользователь
BEGIN
    UnblockUser(9999);
END; 
/

-- Корректный тест
BEGIN
    UnblockUser(5);
END; 
/

--AddSalesman
--(Fullname, Password_Hash, HireDate)

-- Дата найма в будущем
BEGIN
    AddSalesman('Future Seller', '123', TRUNC(SYSDATE) + 1);
END; 
/

-- Пустое имя
BEGIN
    AddSalesman(NULL, '123', TRUNC(SYSDATE) - 1);
END; 
/

-- Пустой пароль
BEGIN
    AddSalesman('NoPass', NULL, TRUNC(SYSDATE) - 1);
END; 
/

-- Корректный тест
BEGIN
    AddSalesman('Salesman One', '123', TRUNC(SYSDATE) - 30);
END; 
/


--UpdateSalesman
--(ID, Fullname)

-- Несуществующий продавец
BEGIN
    UpdateSalesman(9999, 'Nobody');
END; 
/

-- Корректный тест
BEGIN
    UpdateSalesman(1, 'Updated Salesman');
END; 
/

--GetSalesmans
--()
BEGIN
    GetSalesmans;
END; 
/

--BlockSalesman
--(ID)

-- Несуществующий продавец
BEGIN
    BlockSalesman(9999);
END; 
/

-- Корректный тест
BEGIN
    BlockSalesman(26);
END; 
/


--UnblockSalesman
--(ID)

-- Несуществующий продавец
BEGIN
    UnblockSalesman(9999);
END; 
/

-- Корректный тест
BEGIN
    UnblockSalesman(26);
END; 
/


--AddAttractionsCategory
--(NameCategory)

-- Дубликат категории
BEGIN
    AddAttractionsCategory('Детские');
END; 
/

-- Корректный тест
BEGIN
    AddAttractionsCategory('Kids');
END; 
/


--GetAttractionsCategory
--()
BEGIN
    GetAttractionsCategory;
END; 
/

--UpdateAttractionsCategory
--(ID, NameCategory)

-- Несуществующая категория
BEGIN
    UpdateAttractionsCategory(9999, 'Ghost');
END; 
/

-- Корректный тест
BEGIN
    UpdateAttractionsCategory(1, 'Extreme Plus');
END; 
/


--DeleteAttractionsCategory
--(ID)

-- Несуществующая категория
BEGIN
    DeleteAttractionsCategory(9999);
END; 
/

-- Корректный тест
BEGIN
    DeleteAttractionsCategory(11);
END; 
/


--AddAttractions
--(CategoryID, AgeLimit, NameAttraction, FearLevel)

-- Возраст меньше допустимого
BEGIN
    AddAttractions(1, -1, 'Bad Age', 5);
END; 
/

-- Возраст больше допустимого
BEGIN
    AddAttractions(1, 30, 'Bad Age', 5);
END; 
/

-- Уровень страха больше допустимого
BEGIN
    AddAttractions(1, 10, 'Bad Fear', 20);
END; 
/

-- Несуществующая категория
BEGIN
    AddAttractions(9999, 10, 'No Category', 5);
END; 
/

-- Корректный тест
BEGIN
    AddAttractions(1, 12, 'Roller Coaster X', 8);
END; 
/


--GetAttractions
--()
BEGIN
    GetAttractions;
END; 
/

-- UpdateAttractions
-- (ID, CategoryID, AgeLimit, NameAttraction, FearLevel)

-- Некорректный возраст 
BEGIN
    UpdateAttractions(1, 1, -1, N'X', 5);
END;
/

--  Некорректный возраст 
BEGIN
    UpdateAttractions(1, 1, 25, N'X', 5);
END;
/

-- Некорректный уровень страха 
BEGIN
    UpdateAttractions(1, 1, 10, N'X', -1);
END;
/

--  Некорректный уровень страха 
BEGIN
    UpdateAttractions(1, 1, 10, N'X', 15);
END;
/

-- Несуществующая категория 
BEGIN
    UpdateAttractions(1, 999, 10, N'X', 5);
END;
/

-- Несуществующий аттракцион 
BEGIN
    UpdateAttractions(9999, 1, 10, N'Ghost', 5);
END;
/

-- Дубликат имени аттракциона 
BEGIN
    UpdateAttractions(1, 1, 10, N'Экстрим X', 5);
END;
/

-- Позитивный тест – корректные данные
BEGIN
    UpdateAttractions(1, 2, 12, N'NewAttraction', 7);
END;
/


--DeleteAttractions
--(ID)

-- Несуществующий аттракцион
BEGIN
    DeleteAttractions(9999);
END; 
/

-- Корректный тест
BEGIN
    DeleteAttractions(19);
END; 
/

--AddTickets
--(AttractionID, Price, TotalCount)

-- Отрицательная цена
BEGIN
    AddTickets(1, -100, 10);
END; 
/

-- Отрицательное количество
BEGIN
    AddTickets(1, 100, -10);
END; 
/

-- Несуществующий аттракцион
BEGIN
    AddTickets(9999, 100, 10);
END; 
/

-- Корректный тест
BEGIN
    AddTickets(2, 500, 100);
END; 
/


--GetTickets
--()
BEGIN
    GetTickets;
END; 
/

--UpdateTickets
--(ID, Price, TotalCount)

-- Отрицательные значения
BEGIN
    UpdateTickets(1, -50, 10);
END; 
/

-- Несуществующий билет
BEGIN
    UpdateTickets(9999, 100, 10);
END; 
/

-- Корректный тест
BEGIN
    UpdateTickets(1, 600, 80);
END; 
/

--DeleteTickets
--(ID)

-- Несуществующий билет
BEGIN
    DeleteTickets(9999);
END; 
/

-- Корректный тест
BEGIN
    DeleteTickets(19);
END; 
/

--AddReservations
--(AttractionID, UserID, DateReservation)

-- Дата в прошлом
BEGIN
    AddReservations(1, 1, TRUNC(SYSDATE) - 1);
END; 
/

-- Несуществующий пользователь
BEGIN
    AddReservations(1, 9999, TRUNC(SYSDATE) + 1);
END; 
/

-- Несуществующий аттракцион
BEGIN
    AddReservations(9999, 1, TRUNC(SYSDATE) + 1);
END; 
/

-- Корректный тест
BEGIN
    AddReservations(1, 1, TRUNC(SYSDATE) + 5);
END; 
/

--GetReservations
--()
BEGIN
    GetReservations;
END; 
/

--UpdateReservations
--(ID, DateReservation)

-- Дата в прошлом
BEGIN
    UpdateReservations(1, TRUNC(SYSDATE) - 1);
END; 
/

-- Несуществующая бронь
BEGIN
    UpdateReservations(9999, TRUNC(SYSDATE) + 1);
END; 
/

-- Корректный тест
BEGIN
    UpdateReservations(1, TRUNC(SYSDATE) + 10);
END; 
/

--DeleteReservations
--(ID)

-- Несуществующая бронь
BEGIN
    DeleteReservations(9999);
END; 
/

-- Корректный тест
BEGIN
    DeleteReservations(3);
END; 
/

--AddFilters
--(NameFilter, FilterType, MinValue, MaxValue)

-- Минимум больше максимума
BEGIN
    AddFilters('Bad', 'Age', 10, 5);
END; 
/

-- Некорректный тип фильтра
BEGIN
    AddFilters('Bad', 'Color', 1, 10);
END; 
/

-- Корректный тест
BEGIN
    AddFilters('Age 10-20', 'Age', 10, 20);
END; 
/


--GetFilters
--()
BEGIN
    GetFilters;
END; 
/

--UpdateFilters
--(ID, MinValue, MaxValue)

-- Отрицательные значения
BEGIN
    UpdateFilters(1, -1, 10);
END; 
/

-- Несуществующий фильтр
BEGIN
    UpdateFilters(9999, 1, 10);
END; 
/

-- Корректный тест
BEGIN
    UpdateFilters(1, 12, 18);
END; 
/


--DeleteFilters
--(ID)

-- Несуществующий фильтр
BEGIN
    DeleteFilters(9999);
END; 
/

-- Корректный тест
BEGIN
    DeleteFilters(3);
END; 
/


--AddAttractionsSalesmans
--(AttractionID, SalesmanID, AssignedDate)

-- Несуществующий аттракцион
BEGIN
    AddAttractionsSalesmans(9999, 1, TRUNC(SYSDATE));
END; 
/

-- Несуществующий продавец
BEGIN
    AddAttractionsSalesmans(1, 9999, TRUNC(SYSDATE));
END; 
/

-- Дата назначения в будущем
BEGIN
    AddAttractionsSalesmans(1, 1, TRUNC(SYSDATE) + 10);
END; 
/

-- Корректный тест
BEGIN
    AddAttractionsSalesmans(1, 1, TRUNC(SYSDATE));
END; 
/


--GetAttractionsSalesmans
--()
BEGIN
    GetAttractionsSalesmans;
END; 
/

--UpdateAttractionsSalesmans
--(ID, SalesmanID)

-- Несуществующая связь
BEGIN
    UpdateAttractionsSalesmans(9999, 1);
END; 
/

-- Несуществующий продавец
BEGIN
    UpdateAttractionsSalesmans(1, 9999);
END; 
/

-- Корректный тест
BEGIN
    UpdateAttractionsSalesmans(1, 2);
END; 
/


--DeleteAttractionsSalesmans
--(ID)

-- Несуществующая связь
BEGIN
    DeleteAttractionsSalesmans(9999);
END; 
/

-- Корректный тест
BEGIN
    DeleteAttractionsSalesmans(4);
END; 
/

--GetAnalyticsSalesman
--()
BEGIN
    GetAnalyticsSalesman;
END; 
/


--DeleteAnalyticsSalesman
--(ID)

-- Несуществующая аналитика
BEGIN
    DeleteAnalyticsSalesman(9999);
END; 
/

-- Корректный тест
BEGIN
    DeleteAnalyticsSalesman(4);
END; 
/

--GetAnalyticsAdmin
--()
BEGIN
    GetAnalyticsAdmin;
END; 
/

--DeleteAnalyticsAdmin
--(ID)

-- Несуществующая аналитика
BEGIN
    DeleteAnalyticsAdmin(9999);
END; 
/

-- Корректный тест
BEGIN
    DeleteAnalyticsAdmin(2);
END; 
/

--GenerateAdminAnalytics
--(PeriodStart, PeriodEnd, FilterID)

-- Конец периода раньше начала
BEGIN
    GenerateAdminAnalytics(SYSDATE, SYSDATE - 10, NULL);
END; 
/

-- Несуществующий фильтр
BEGIN
    GenerateAdminAnalytics(SYSDATE - 30, SYSDATE, 9999);
END; 
/

-- Корректный тест
BEGIN
    GenerateAdminAnalytics(SYSDATE - 365, SYSDATE + 10, 1);
END; 
/


--FilterUsers
--(MinAge, MaxAge, NamePattern, MinTotalTickets, MaxTotalTickets, MinUsedTickets, MaxUsedTickets, IsActive)

--  Минимальный возраст больше максимального
BEGIN
    FilterUsers(30, 18, NULL, NULL, NULL, NULL, NULL, 1);
END;
/

--  Некорректный флаг активности
BEGIN
    FilterUsers(18, 30, NULL, NULL, NULL, NULL, NULL, 5);
END;
/

-- Корректный фильтр
BEGIN
    FilterUsers(18, 30, null, 0, 100, 0, 50, 1);
END;
/

--FilterSalesmans
--(NamePattern, MinTotalSales, MaxTotalSales, MinTicketsSold, MaxTicketsSold, IsActive)

--  Минимальные продажи больше максимальных
BEGIN
    FilterSalesmans('Sale', 1000, 100, NULL, NULL, 1);
END;
/

--  Некорректный флаг активности
BEGIN
    FilterSalesmans('Sale', NULL, NULL, NULL, NULL, 3);
END;
/

-- Корректный фильтр
BEGIN
    FilterSalesmans(null, 0, 100000, 0, 10000, 1);
END;
/

--PROC_FilterAttractions_DBMS
--(NamePattern, Category_ID, MinPrice, MaxPrice, MinAgeLimit, MaxAgeLimit, MinFearLevel, MaxFearLevel, MinPopularity, MaxPopularity, MinRevenue, MaxRevenue)

-- Минимальные значения больше максимальных
BEGIN
    PROC_FilterAttractions_DBMS('Coaster', NULL, 1000, 100, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL);
END;
/

--  Несуществующая категория
BEGIN
    PROC_FilterAttractions_DBMS('Coaster', 9999, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL);
END;
/

-- Корректный фильтр
BEGIN
    PROC_FilterAttractions_DBMS(null, 1, 1, 2000, 10, 18, 2, 9, 0, 1000, 0, 1000000);
END;
/

--GetTicketsSales
--()
BEGIN
    GetTicketsSales();
END; 
/

--InsertLargeAttractionsSimple
--()
BEGIN
    InsertLargeAttractionsSimple;
END; 
/

--ExportAnalyticsAdminJSON
--()
BEGIN
    ExportAnalyticsAdminJSON;
END; 
/

--import_attractions_json
--()
BEGIN
    import_attractions_json;
END; 


--OPTIONAL!!! (ведет за собой чистку таблиц каскадом)
--DeleteUser
--(UserID)

-- Несуществующий пользователь
BEGIN
    DeleteUser(9999);
END; 
/

-- Корректный тест
BEGIN
    DeleteUser(33);
END; 
/

--OPTIONAL (Ведет за собой каскадную чистку таблиц)
--DeleteSalesman
--(ID)

-- Несуществующий продавец
BEGIN
    DeleteSalesman(9999);
END; 
/

-- Корректный тест
BEGIN
    DeleteSalesman(25);
END; 
/
