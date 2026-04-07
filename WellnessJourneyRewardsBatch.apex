global class WellnessJourneyRewardsBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {

    global Date startDate;
    global Date endDate;

    global WellnessJourneyRewardsBatch() {
        startDate = getStartDate();
        endDate = getEndDate();

        System.debug('startDate: ' + startDate);
        System.debug('endDate: ' + endDate);
    }

    global Database.QueryLocator start(Database.BatchableContext BC) {
        String query =
            'SELECT Id, Name, OwnerId, Owner.Name, Owner.Email, Owner.Username ' +
            'FROM Wellness_Journey__c ' +
            'WHERE Status__c = \'Complete\' ' +
            'AND Completion_Date__c >= :startDate ' +
            'AND Completion_Date__c <= :endDate ' +
            'ORDER BY OwnerId, Completion_Date__c';

        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext BC, List<Wellness_Journey__c> scope) {
        Map<Id, Integer> userGoalCountMap = new Map<Id, Integer>();
        Set<Id> uniqueUserIds = new Set<Id>();
        List<Map<String, Object>> usersListMap = new List<Map<String, Object>>();

        for (Wellness_Journey__c journey : scope) {
            if (!userGoalCountMap.containsKey(journey.OwnerId)) {
                userGoalCountMap.put(journey.OwnerId, 0);
            }

            Integer goalCount = userGoalCountMap.get(journey.OwnerId);
            goalCount++;
            userGoalCountMap.put(journey.OwnerId, goalCount);

            if (goalCount >= 12 && !uniqueUserIds.contains(journey.OwnerId)) {
                uniqueUserIds.add(journey.OwnerId);

                Map<String, Object> userObj = new Map<String, Object>();
                userObj.put('userId', journey.OwnerId);
                userObj.put('fullName', journey.Owner.Name);
                userObj.put('email', journey.Owner.Email);
                userObj.put('username', journey.Owner.Username);

                usersListMap.add(userObj);
            }
        }

        if (!usersListMap.isEmpty()) {
            String jsonBody = JSON.serialize(usersListMap);
            Integer responseCode = RewardsCalloutService.submitUsersForRewardCallout(jsonBody);
            System.debug('HTTP Response Code: ' + responseCode);
        }
    }

    global void finish(Database.BatchableContext BC) {
    }

    private Date getStartDate() {
        Date today = Date.today();

        Integer currentYear = today.year();
        Integer currentMonth = today.month();

        Integer previousQuarterStartMonth = ((currentMonth - 1) / 3) * 3 + 1 - 3;

        if (previousQuarterStartMonth <= 0) {
            previousQuarterStartMonth += 12;
            currentYear--;
        }

        return Date.newInstance(currentYear, previousQuarterStartMonth, 1);
    }

    private Date getEndDate() {
        Date previousQuarterStartDate = getStartDate();
        return previousQuarterStartDate.addMonths(3).addDays(-1);
    }
}