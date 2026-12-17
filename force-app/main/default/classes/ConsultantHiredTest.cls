@isTest
private class ConsultantHiredTest {

    private static Hiring__c createHiring(Boolean withPosition) {

        Account employer = new Account(
            Name = 'Event Test Employer'
        );
        insert employer;

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'Test',
            Last_Name__c = 'Consultant',
            Email__c = 'event@example.com',
            DOB__c = Date.newInstance(2000, 1, 1),
            Gender__c = 'Male',
            Education__c = 'BTech'
        );
        insert consultant;

        Hiring__c hiring = new Hiring__c(
            Consultant__c = consultant.Id,
            Employer__c = employer.Id,
            Hire_Date__c = Date.today()
        );

        if (withPosition) {

            Position__c position = new Position__c(
                Name = 'Event Test Position',
                Employer__c = employer.Id,
                Openings__c = 3,
                Status__c = 'Open',
                Hourly_Rate__c = 1000
            );

            insert position;

            hiring.Position__c = position.Id;
        }

        return hiring;
    }

    @isTest
    static void testHireLogCreated() {

        Hiring__c hiring = createHiring(true);

        Test.startTest();

        insert hiring;

        Test.getEventBus().deliver();

        Test.stopTest();

        Hire_Log__c hireLog = [
            SELECT Hiring_ID__c, Consultant__c,
                   Employer__c, Position__c, Hire_Date__c
            FROM Hire_Log__c
            WHERE Hiring_ID__c = :hiring.Id
        ];

        System.assertEquals(
            String.valueOf(hiring.Id),
            hireLog.Hiring_ID__c,
            'Hiring ID should match.'
        );

        System.assertEquals(
            hiring.Consultant__c,
            hireLog.Consultant__c,
            'Consultant should match.'
        );

        System.assertEquals(
            hiring.Employer__c,
            hireLog.Employer__c,
            'Employer should match.'
        );

        System.assertEquals(
            hiring.Position__c,
            hireLog.Position__c,
            'Position should match.'
        );

        System.assertEquals(
            hiring.Hire_Date__c,
            hireLog.Hire_Date__c,
            'Hire date should match.'
        );
    }

    @isTest
    static void testHiringWithoutPosition() {

        Hiring__c hiring = createHiring(false);

        Test.startTest();

        insert hiring;

        Test.getEventBus().deliver();

        Test.stopTest();

        Hire_Log__c hireLog = [
            SELECT Consultant__c, Employer__c, Position__c
            FROM Hire_Log__c
            WHERE Hiring_ID__c = :hiring.Id
        ];

        System.assertEquals(
            null, hireLog.Position__c,
            'Position should remain empty.'
        );

        System.assertEquals(
            hiring.Consultant__c,
            hireLog.Consultant__c,
            'Consultant should still be recorded.'
        );

        System.assertEquals(
            hiring.Employer__c,
            hireLog.Employer__c,
            'Employer should still be recorded.'
        );
    }

    @isTest
    static void testDuplicateEvent() {

        Hiring__c hiring = createHiring(true);

        Test.startTest();

        insert hiring;

        Test.getEventBus().deliver();

        Consultant_Hired__e duplicateEvent =
            new Consultant_Hired__e(
                Hiring_ID__c = hiring.Id,
                Consultant_ID__c = hiring.Consultant__c,
                Employer_ID__c = hiring.Employer__c,
                Position_ID__c = hiring.Position__c,
                Hire_Date__c = hiring.Hire_Date__c
            );

        Database.SaveResult result =
            EventBus.publish(duplicateEvent);

        System.assertEquals(
            true, result.isSuccess(),
            'Duplicate event should be accepted for publishing.'
        );

        Test.getEventBus().deliver();

        Test.stopTest();

        Integer logCount = [
            SELECT COUNT()
            FROM Hire_Log__c
            WHERE Hiring_ID__c = :hiring.Id
        ];

        System.assertEquals(
            1, logCount,
            'Duplicate events should not create duplicate logs.'
        );
    }
}