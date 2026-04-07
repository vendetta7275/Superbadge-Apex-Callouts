@isTest
global class RewardsCalloutServiceMock implements HttpCalloutMock {

    global Integer statusCode;
    global String responseBody;

    global RewardsCalloutServiceMock(Integer statusCode, String responseBody) {
        this.statusCode = statusCode;
        this.responseBody = responseBody;
    }

    global HttpResponse respond(HttpRequest req) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(statusCode);
        res.setHeader('Content-Type', 'application/json');
        res.setBody(responseBody);
        return res;
    }
}