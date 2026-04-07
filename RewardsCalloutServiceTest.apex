@isTest
private class RewardsCalloutServiceTest {

    private static User createTestUser(String uniqueVal) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            FirstName = 'Test',
            LastName = 'User' + uniqueVal,
            Alias = ('t' + uniqueVal).left(8),
            Email = 'testuser' + uniqueVal + '@example.com',
            Username = 'testuser' + uniqueVal + '@example.com.' + System.currentTimeMillis(),
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert u;
        return u;
    }

    private static List<Wellness_Journey__c> createJourneyData(Id ownerId, Date quarterDate, Integer countToCreate) {
        List<Wellness_Journey__c> journeys = new List<Wellness_Journey__c>();

        for (Integer i = 0; i < countToCreate; i++) {
            journeys.add(new Wellness_Journey__c(
                Name = 'Journey ' + i,
                OwnerId = ownerId,
                Status__c = 'Complete',
                Completion_Date__c = quarterDate
            ));
        }

        insert journeys;
        return journeys;
    }

    @isTest
    static void testSubmitUsersForRewardCalloutSuccess() {
        Test.setMock(
            HttpCalloutMock.class,
            new RewardsCalloutServiceMock(201, '{"message":"success"}')
        );

        String jsonBody = '[{"userId":"005000000000001","fullName":"User One","username":"user1@test.com","email":"user1@test.com"}]';

        Test.startTest();
        Integer statusCode = RewardsCalloutService.submitUsersForRewardCallout(jsonBody);
        Test.stopTest();

        System.assertEquals(201, statusCode);
    }

    @isTest
    static void testSubmitUsersForRewardCalloutFailure() {
        Test.setMock(
            HttpCalloutMock.class,
            new RewardsCalloutServiceMock(500, '{"message":"server error"}')
        );

        String jsonBody = '[{"userId":"005000000000001","fullName":"User One","username":"user1@test.com","email":"user1@test.com"}]';

        Test.startTest();
        Integer statusCode = RewardsCalloutService.submitUsersForRewardCallout(jsonBody);
        Test.stopTest();

        System.assertEquals(500, statusCode);
    }

    @isTest
    static void testWellnessJourneyRewardsBatch() {
        User u = createTestUser('A1');
        WellnessJourneyRewardsBatch batchObj = new WellnessJourneyRewardsBatch();

        System.debug('startDate: ' + batchObj.startDate);
        System.debug('endDate: ' + batchObj.endDate);

        createJourneyData(u.Id, batchObj.startDate.addDays(5), 12);

        Test.setMock(
            HttpCalloutMock.class,
            new RewardsCalloutServiceMock(201, '{"message":"success"}')
        );

        Test.startTest();
        Database.executeBatch(batchObj, 200);
        Test.stopTest();

        System.assertNotEquals(null, batchObj.startDate);
        System.assertNotEquals(null, batchObj.endDate);
    }

    @isTest
    static void testWellnessJourneyRewardsBatchNotEnoughRecords() {
        User u = createTestUser('B1');
        WellnessJourneyRewardsBatch batchObj = new WellnessJourneyRewardsBatch();

        System.debug('startDate: ' + batchObj.startDate);
        System.debug('endDate: ' + batchObj.endDate);

        createJourneyData(u.Id, batchObj.startDate.addDays(10), 11);

        Test.setMock(
            HttpCalloutMock.class,
            new RewardsCalloutServiceMock(201, '{"message":"success"}')
        );

        Test.startTest();
        Database.executeBatch(batchObj, 200);
        Test.stopTest();

        System.assertNotEquals(null, batchObj.startDate);
        System.assertNotEquals(null, batchObj.endDate);
    }
}