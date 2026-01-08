-- ==============================
-- SellTicket
-- (TicketId, ReservationId, SalesmanId)
-- ==============================

-- Тест на несуществующий билет
BEGIN
    SellTicket(100, 1, 1);
END;
/

-- Тест на несуществующую регистрацию
BEGIN
    SellTicket(1, 100, 1);
END;
/

-- Тест на несуществующего продавца
BEGIN
    SellTicket(1, 1, 100);
END;
/

-- Резервация на уже заброненный билет
BEGIN
    SellTicket(5, 5, 1);
END;
/

-- Не соотвевтвие билета аттракциону
BEGIN
    SellTicket(10, 20, 3);
END;
/

-- Корректная продажа билета (TicketId=1, ReservationId=19, SalesmanId=1)
BEGIN
    SellTicket(1, 20, 1);
END;
/

-- ==============================
-- CancelTicketSale
-- (TicketsSalesId, SalesmanId)
-- ==============================

-- Отмена своей продажи
BEGIN
    CancelTicketSale(1, 5);
END;
/

-- Несуществующая продажа
BEGIN
    CancelTicketSale(9999, 1);
END;
/

-- Корректная отмена продажи (TicketsSalesId=28, SalesmanId=1)
BEGIN
    CancelTicketSale(19, 1);
END;
/

-- ==============================
-- UpdateTicketSale
-- (TicketSalesId, SalesmanId, NewTicketId)
-- ==============================

-- Несуществующая продажа
BEGIN
    UpdateTicketSale(9999, 1, 2);
END;
/

-- Попытка изменить чужую продажу
BEGIN
    UpdateTicketSale(1, 3, 2);
END;
/

-- Замена билета на несуществующий
BEGIN
    UpdateTicketSale(1, 1, 9999);
END;
/

-- Корректное обновление билета
BEGIN
    UpdateTicketSale(3, 3, 2);
END;
/

-- ==============================
-- ViewAssignedAttractions
-- (SalesmanId)
-- ==============================

-- Несуществующий продавец
BEGIN
    ViewAssignedAttractions(9999);
END;
/

-- Продавец с закреплёнными аттракционами
BEGIN
    ViewAssignedAttractions(1);
END;
/

-- ==============================
-- ViewMySales
-- (SalesmanId)
-- ==============================

-- Несуществующий продавец
BEGIN
    ViewMySales(9999);
END;
/

-- Продавец с продажами
BEGIN
    ViewMySales(1);
END;
/

-- ==============================
-- ViewReservationsByAttractions
-- (SalesmanId)
-- ==============================

-- Несуществующий продавец
BEGIN
    ViewReservationsByAttractions(9999);
END;
/

-- Продавец с бронями
BEGIN
    ViewReservationsByAttractions(1);
END;
/

-- ==============================
-- GenerateSalesmanAnalytics
-- (SalesmanId, PeriodStart, PeriodEnd, FilterID)
-- ==============================

-- Несуществующий продавец
BEGIN
    GenerateSalesmanAnalytics(9999);
END;
/

-- Продавец с продажами (SalesmanId=1, FilterId=3)
BEGIN
    GenerateSalesmanAnalytics(1, TO_DATE('2024-01-01','YYYY-MM-DD'), TO_DATE('2025-12-31','YYYY-MM-DD'), 3);
END;
/
