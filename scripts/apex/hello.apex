RestRequest request = new RestRequest();

request.requestURI = '/services/apexrest/consultants/';
request.httpMethod = 'POST';

request.requestBody = Blob.valueOf(
    '{"First_Name__c":"Aman",'
    + '"Last_Name__c":"Sharma",'
    + '"Email__c":"aman.ex11@example.com",'
    + '"DOB__c":"2000-01-15",'
    + '"Gender__c":"Male",'
    + '"Education__c":"BTech",'
    + '"Married__c":false}'
);

RestContext.request = request;
RestContext.response = new RestResponse();

ConsultantRestAPI.createConsultant();

System.debug(
    'Status Code: ' +
    RestContext.response.statusCode
);

System.debug(
    'Response: ' +
    RestContext.response.responseBody.toString()
);