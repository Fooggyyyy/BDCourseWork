CREATE INDEX IDX_Attractions_CategoryID ON Attractions(Category_ID);
CREATE INDEX IDX_Tickets_AttractionID ON Tickets(Attraction_ID);
CREATE INDEX IDX_Reservations_UserID ON Reservations(User_ID);
CREATE INDEX IDX_Reservations_AttractionID ON Reservations(Attraction_ID);
