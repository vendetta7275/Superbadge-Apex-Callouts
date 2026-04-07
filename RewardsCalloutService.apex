public class RewardsCalloutService {

    public static Integer submitUsersForRewardCallout(String jsonBody) {
        Http http = new Http();
        HttpRequest req = new HttpRequest();

        req.setEndpoint('callout:IntegrationSB__BalancedLiving/rewards');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(jsonBody);

        HttpResponse res = http.send(req);
        return res.getStatusCode();
    }
}