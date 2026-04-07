@isTest
private class AccessibilityProjectBillingTest {

    @isTest
    static void testCallBillingServiceSuccess() {
        Accessibility_Project__c accProject = new Accessibility_Project__c();
        accProject.Amount__c = 100.00;
        insert accProject;
         Test.startTest();

        Test.setMock(WebServiceMock.class, new BillingServiceMock());

       
        AccessibilityProjectBilling.callBillingService(accProject.Id, accProject.Amount__c);
        Test.stopTest();

        accProject = [
            SELECT Status__c
            FROM Accessibility_Project__c
            WHERE Id = :accProject.Id];

        System.assertEquals('Complete', accProject.Status__c);
    }

}