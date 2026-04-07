@isTest
global class BillingCalloutServiceMock implements WebServiceMock {

    global String responseStatus;
    global Boolean throwError;

    global BillingCalloutServiceMock() {
        this.responseStatus = 'ok';
        this.throwError = false;
    }

    global BillingCalloutServiceMock(String responseStatus, Boolean throwError) {
        this.responseStatus = responseStatus;
        this.throwError = throwError;
    }

    global void doInvoke(
        Object stub,
        Object request,
        Map<String, Object> response,
        String endpoint,
        String soapAction,
        String requestName,
        String responseNS,
        String responseName,
        String responseType
    ) {
        if (throwError) {
            throw new CalloutException('Simulated SOAP service failure');
        }

        BillingServiceProxy.billProjectResponse_element resp =
            new BillingServiceProxy.billProjectResponse_element();

        resp.status = responseStatus;
        response.put('response_x', resp);
    }
}