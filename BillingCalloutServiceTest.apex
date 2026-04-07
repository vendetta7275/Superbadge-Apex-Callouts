@isTest
private class BillingCalloutServiceTest {

    private static Accessibility_Project__c createProject(String statusVal) {
        Accessibility_Project__c accProject = new Accessibility_Project__c(
            Status__c = statusVal
        );
        insert accProject;
        return accProject;
    }

    @isTest
    static void testCallBillingServiceSuccess() {
        Accessibility_Project__c accProject = createProject('Pending');

        Test.setMock(WebServiceMock.class, new BillingServiceMock());

        Test.startTest();
        AccessibilityProjectBilling.callBillingService(accProject.Id, 1500);
        Test.stopTest();

        Accessibility_Project__c updatedProject = [
            SELECT Id, Status__c
            FROM Accessibility_Project__c
            WHERE Id = :accProject.Id
            LIMIT 1
        ];

        System.assertEquals('Complete', updatedProject.Status__c);
    }

    @isTest
    static void testCallBillingServiceFailureResponse() {
        Accessibility_Project__c accProject = createProject('Pending');

        Test.setMock(WebServiceMock.class, new BillingServiceMockFailure());

        Test.startTest();
        AccessibilityProjectBilling.callBillingService(accProject.Id, 500);
        Test.stopTest();

        Accessibility_Project__c unchangedProject = [
            SELECT Id, Status__c
            FROM Accessibility_Project__c
            WHERE Id = :accProject.Id
            LIMIT 1
        ];

        System.assertEquals('Pending', unchangedProject.Status__c);
    }

    @isTest
    static void testBillingServiceProxyDirectCall() {
        BillingServiceProxy.InvoicesPortSoap11 stub = new BillingServiceProxy.InvoicesPortSoap11();

        BillingServiceProxy.project req = new BillingServiceProxy.project();
        req.projectid = 'a00123456789012AAA';
        req.billAmount = 2500.00;
        req.username = 'testUser';
        req.password = 'testPassword';

        Test.setMock(WebServiceMock.class, new BillingServiceMock());

        Test.startTest();
        String status = stub.billProject(req);
        Test.stopTest();

        System.assertEquals('ok', status);
    }
}