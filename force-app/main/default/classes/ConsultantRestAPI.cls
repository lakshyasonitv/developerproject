@RestResource(urlMapping='/consultants/*')
global with sharing class ConsultantRestAPI {

    @HttpGet
    global static void getConsultant() {

        String email = RestContext.request.params.get('email');

        if (String.isBlank(email)) {

            sendResponse(400, new Map<String, Object>{
                'message' => 'Email is required.'
            });

            return;
        }

        try {

            List<Consultant__c> consultants = [
                SELECT Id, Name, First_Name__c,
                       Last_Name__c, Email__c,
                       DOB__c, Gender__c,
                       Education__c, Married__c
                FROM Consultant__c
                WHERE Email__c = :email
                WITH USER_MODE
                LIMIT 1
            ];

            if (consultants.isEmpty()) {

                sendResponse(404, new Map<String, Object>{
                    'message' => 'Consultant not found.'
                });

                return;
            }

            sendResponse(200, consultants[0]);

        } catch (Exception e) {

            sendResponse(500, new Map<String, Object>{
                'message' => 'Unable to retrieve consultant.'
            });
        }
    }

    @HttpPost
    global static void createConsultant() {

        try {

            Consultant__c input = (Consultant__c)
                JSON.deserialize(
                    RestContext.request.requestBody.toString(),
                    Consultant__c.class
                );

            if (input == null ||
                String.isBlank(input.Last_Name__c) ||
                String.isBlank(input.Email__c)) {

                sendResponse(400, new Map<String, Object>{
                    'message' => 'Last name and email are required.'
                });

                return;
            }

            // Only allow supported fields to be created.
            Consultant__c consultant = new Consultant__c(
                First_Name__c = input.First_Name__c,
                Last_Name__c = input.Last_Name__c,
                Email__c = input.Email__c,
                DOB__c = input.DOB__c,
                Gender__c = input.Gender__c,
                Education__c = input.Education__c,
                Married__c = input.Married__c
            );

            insert as user consultant;

            sendResponse(201, new Map<String, Object>{
                'message' => 'Consultant created successfully.',
                'id' => consultant.Id
            });

        } catch (DmlException e) {

            if (e.getDmlStatusCode(0) ==
                'DUPLICATE_VALUE') {

                sendResponse(409, new Map<String, Object>{
                    'message' => 'Consultant already exists.'
                });

            } else {

                sendResponse(400, new Map<String, Object>{
                    'message' => 'Unable to create consultant. Check the supplied fields and permissions.'
                });
            }

        } catch (JSONException e) {

            sendResponse(400, new Map<String, Object>{
                'message' => 'Invalid JSON request.'
            });

        } catch (Exception e) {

            sendResponse(500, new Map<String, Object>{
                'message' => 'Unable to create consultant.'
            });
        }
    }

    private static void sendResponse(
        Integer statusCode,
        Object body
    ) {

        RestContext.response.statusCode = statusCode;

        RestContext.response.addHeader(
            'Content-Type',
            'application/json'
        );

        RestContext.response.responseBody =
            Blob.valueOf(JSON.serialize(body));
    }
}