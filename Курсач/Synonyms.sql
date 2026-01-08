CREATE OR REPLACE PUBLIC SYNONYM AddUser FOR System.AddUser; 
CREATE OR REPLACE PUBLIC SYNONYM GetUsers FOR System.GetUsers; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateUser FOR System.UpdateUser; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateUserUsers FOR System.UpdateUserUsers;
CREATE OR REPLACE PUBLIC SYNONYM DeleteUser FOR System.DeleteUser; 
CREATE OR REPLACE PUBLIC SYNONYM BlockUser FOR System.BlockUser; 
CREATE OR REPLACE PUBLIC SYNONYM UnblockUser FOR System.UnblockUser; 

CREATE OR REPLACE PUBLIC SYNONYM AddSalesman FOR System.AddSalesman; 
CREATE OR REPLACE PUBLIC SYNONYM GetSalesmans FOR System.GetSalesmans; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateSalesman FOR System.UpdateSalesman; 
CREATE OR REPLACE PUBLIC SYNONYM DeleteSalesman FOR System.DeleteSalesman; 
CREATE OR REPLACE PUBLIC SYNONYM BlockSalesman FOR System.BlockSalesman; 
CREATE OR REPLACE PUBLIC SYNONYM UnblockSalesman FOR System.UnblockSalesman; 

CREATE OR REPLACE PUBLIC SYNONYM AddAttractions FOR System.AddAttractions; 
CREATE OR REPLACE PUBLIC SYNONYM GetAttractions FOR System.GetAttractions; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateAttractions FOR System.UpdateAttractions; 
CREATE OR REPLACE PUBLIC SYNONYM DeleteAttractions FOR System.DeleteAttractions; 

CREATE OR REPLACE PUBLIC SYNONYM AddAttractionsCategory FOR System.AddAttractionsCategory; 
CREATE OR REPLACE PUBLIC SYNONYM GetAttractionsCategory FOR System.GetAttractionsCategory; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateAttractionsCategory FOR System.UpdateAttractionsCategory; 
CREATE OR REPLACE PUBLIC SYNONYM DeleteAttractionsCategory FOR System.DeleteAttractionsCategory; 

CREATE OR REPLACE PUBLIC SYNONYM AddAttractionsSalesmans FOR System.AddAttractionsSalesmans; 
CREATE OR REPLACE PUBLIC SYNONYM GetAttractionsSalesmans FOR System.GetAttractionsSalesmans; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateAttractionsSalesmans FOR System.UpdateAttractionsSalesmans; 
CREATE OR REPLACE PUBLIC SYNONYM DeleteAttractionsSalesmans FOR System.DeleteAttractionsSalesmans; 

CREATE OR REPLACE PUBLIC SYNONYM AddTickets FOR System.AddTickets; 
CREATE OR REPLACE PUBLIC SYNONYM GetTickets FOR System.GetTickets; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateTickets FOR System.UpdateTickets; 
CREATE OR REPLACE PUBLIC SYNONYM DeleteTickets FOR System.DeleteTickets; 

CREATE OR REPLACE PUBLIC SYNONYM AddReservations FOR System.AddReservations; 
CREATE OR REPLACE PUBLIC SYNONYM GetReservations FOR System.GetReservations; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateReservations FOR System.UpdateReservations; 
CREATE OR REPLACE PUBLIC SYNONYM DeleteReservations FOR System.DeleteReservations; 

CREATE OR REPLACE PUBLIC SYNONYM AddTicketsSales FOR System.AddTicketsSales; 
CREATE OR REPLACE PUBLIC SYNONYM GetTicketsSales FOR System.GetTicketsSales; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateTicketsSales FOR System.UpdateTicketsSales; 
CREATE OR REPLACE PUBLIC SYNONYM DeleteTicketsSales FOR System.DeleteTicketsSales; 

CREATE OR REPLACE PUBLIC SYNONYM AddAnalyticsSalesman FOR System.AddAnalyticsSalesman; 
CREATE OR REPLACE PUBLIC SYNONYM GetAnalyticsSalesman FOR System.GetAnalyticsSalesman; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateAnalyticsSalesman FOR System.UpdateAnalyticsSalesman; 
CREATE OR REPLACE PUBLIC SYNONYM DeleteAnalyticsSalesman FOR System.DeleteAnalyticsSalesman; 

CREATE OR REPLACE PUBLIC SYNONYM AddFilters FOR System.AddFilters;
CREATE OR REPLACE PUBLIC SYNONYM GetFilters FOR System.GetFilters;
CREATE OR REPLACE PUBLIC SYNONYM UpdateFilters FOR System.UpdateFilters;
CREATE OR REPLACE PUBLIC SYNONYM DeleteFilters FOR System.DeleteFilters;

CREATE OR REPLACE PUBLIC SYNONYM AddAnalyticsAdmin FOR System.AddAnalyticsAdmin; 
CREATE OR REPLACE PUBLIC SYNONYM GetAnalyticsAdmin FOR System.GetAnalyticsAdmin; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateAnalyticsAdmin FOR System.UpdateAnalyticsAdmin; 
CREATE OR REPLACE PUBLIC SYNONYM DeleteAnalyticsAdmin FOR System.DeleteAnalyticsAdmin; 

CREATE OR REPLACE PUBLIC SYNONYM FilterAttractionsAdmin FOR System.FilterAttractionsAdmin; 
CREATE OR REPLACE PUBLIC SYNONYM FilterUsers FOR System.FilterUsers; 
CREATE OR REPLACE PUBLIC SYNONYM FilterSalesmans FOR System.FilterSalesmans; 
CREATE OR REPLACE PUBLIC SYNONYM GenerateAdminAnalytics FOR System.GenerateAdminAnalytics; 
CREATE OR REPLACE PUBLIC SYNONYM AssignSalesmanToAttraction FOR System.AssignSalesmanToAttraction; 
CREATE OR REPLACE PUBLIC SYNONYM ExportAnalyticsAdminJSON FOR System.ExportAnalyticsAdminJSON; 
CREATE OR REPLACE PUBLIC SYNONYM ImportAnalyticsAdminJSON FOR System.ImportAnalyticsAdminJSON; 

CREATE OR REPLACE PUBLIC SYNONYM PROC_SearchUsers FOR System.PROC_SearchUsers; 
CREATE OR REPLACE PUBLIC SYNONYM PROC_SearchSalesmans FOR System.PROC_SearchSalesmans; 
CREATE OR REPLACE PUBLIC SYNONYM PROC_SearchAttractions FOR System.PROC_SearchAttractions; 
CREATE OR REPLACE PUBLIC SYNONYM PROC_FilterAttractions_DBMS FOR System.PROC_FilterAttractions_DBMS;

CREATE OR REPLACE PUBLIC SYNONYM SellTicket FOR System.SellTicket; 
CREATE OR REPLACE PUBLIC SYNONYM CancelTicketSale FOR System.CancelTicketSale; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateTicketSale FOR System.UpdateTicketSale; 
CREATE OR REPLACE PUBLIC SYNONYM ViewAssignedAttractions FOR System.ViewAssignedAttractions; 
CREATE OR REPLACE PUBLIC SYNONYM ViewMySales FOR System.ViewMySales; 
CREATE OR REPLACE PUBLIC SYNONYM ViewReservationsByAttractions FOR System.ViewReservationsByAttractions; 
CREATE OR REPLACE PUBLIC SYNONYM GenerateSalesmanAnalytics FOR System.GenerateSalesmanAnalytics; 
CREATE OR REPLACE PUBLIC SYNONYM CreateReservation FOR System.CreateReservation; 
CREATE OR REPLACE PUBLIC SYNONYM CancelReservation FOR System.CancelReservation; 
CREATE OR REPLACE PUBLIC SYNONYM UpdateReservation FOR System.UpdateReservation; 
CREATE OR REPLACE PUBLIC SYNONYM ViewMyReservations FOR System.ViewMyReservations; 
CREATE OR REPLACE PUBLIC SYNONYM FilterAttractions FOR System.FilterAttractions; 
CREATE OR REPLACE PUBLIC SYNONYM ViewAllAttractions FOR System.ViewAllAttractions;
CREATE OR REPLACE PUBLIC SYNONYM import_attractions_json FOR System.import_attractions_json;
CREATE OR REPLACE PUBLIC SYNONYM TopUpBalance FOR System.TopUpBalance;
CREATE OR REPLACE PUBLIC SYNONYM InsertLargeAttractionsSimple FOR System.InsertLargeAttractionsSimple;
