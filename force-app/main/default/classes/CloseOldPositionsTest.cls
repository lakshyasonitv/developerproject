@isTest
private class CloseOldPositionsTest {

    @isTest
    static void testCloseOldPositions() {

        Account employer = new Account(
            Name = 'Test Employer'
        );
        insert employer;

        List<Position__c> positions = new List<Position__c>{
            new Position__c(
                Name = 'No Hiring Position',
                Status__c = 'Open'
            ),
            new Position__c(
                Name = 'Already Filled Position',
                Status__c = 'Filled'
            ),
            new Position__c(
                Name = 'Already Closed Position',
                Status__c = 'Closed'
            )
        };

        for (Position__c position : positions) {
            position.Employer__c = employer.Id;
            position.Openings__c = 3;
            position.Hourly_Rate__c = 1000;
        }

        insert positions;

        Test.startTest();

        Id jobId = Database.executeBatch(
            new CloseOldPositionsBatch(), 200
        );

        Test.stopTest();

        Map<Id, Position__c> results =
            new Map<Id, Position__c>([
                SELECT Id, Status__c
                FROM Position__c
                WHERE Employer__c = :employer.Id
            ]);

        System.assertEquals(
            'Closed',
            results.get(positions[0].Id).Status__c,
            'Position without hiring should be closed.'
        );

        System.assertEquals(
            'Filled',
            results.get(positions[1].Id).Status__c,
            'Filled position should remain unchanged.'
        );

        System.assertEquals(
            'Closed',
            results.get(positions[2].Id).Status__c,
            'Closed position should remain unchanged.'
        );

        AsyncApexJob job = [
            SELECT Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE Id = :jobId
        ];

        System.assertEquals(
            'Completed', job.Status,
            'Batch job should complete.'
        );

        System.assertEquals(
            0, job.NumberOfErrors,
            'Batch job should not have errors.'
        );
    }

    @isTest
    static void testSchedulerExecution() {

        Account employer = new Account(
            Name = 'Scheduler Test Employer'
        );
        insert employer;

        Position__c position = new Position__c(
            Name = 'Scheduler Test Position',
            Employer__c = employer.Id,
            Openings__c = 3,
            Status__c = 'Open',
            Hourly_Rate__c = 1000
        );

        insert position;

        Test.startTest();

        new CloseOldPositionsScheduler().execute(null);

        Test.stopTest();

        position = [
            SELECT Status__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            'Closed',
            position.Status__c,
            'Scheduler should execute the closing batch.'
        );
    }

    @isTest
    static void testNightlySchedule() {

        String cron = '0 0 0 * * ?';

        Test.startTest();

        Id jobId = System.schedule(
            'Test Close Positions Nightly',
            cron,
            new CloseOldPositionsScheduler()
        );

        CronTrigger scheduledJob = [
            SELECT CronExpression, State, TimesTriggered
            FROM CronTrigger
            WHERE Id = :jobId
        ];

        System.assertEquals(
            cron,
            scheduledJob.CronExpression,
            'Job should be scheduled every night.'
        );

        System.assertEquals(
            'WAITING',
            scheduledJob.State,
            'Scheduled job should be waiting.'
        );

        System.assertEquals(
            0,
            scheduledJob.TimesTriggered,
            'Job should not have executed yet.'
        );

        Test.stopTest();
    }

    @isTest
static void testHiringDateBoundary() {

    Account employer = new Account(
        Name = 'Boundary Test Employer'
    );
    insert employer;

    Consultant__c consultant = new Consultant__c(
        First_Name__c = 'Test',
        Last_Name__c = 'Consultant',
        Email__c = 'boundary@example.com',
        DOB__c = Date.newInstance(2000, 1, 1),
        Gender__c = 'Male',
        Education__c = 'BTech'
    );
    insert consultant;

    List<Position__c> positions = new List<Position__c>{
        new Position__c(Name = 'Old Position'),
        new Position__c(Name = 'Recent Position'),
        new Position__c(Name = 'Boundary Position')
    };

    for (Position__c position : positions) {
        position.Employer__c = employer.Id;
        position.Status__c = 'Open';
        position.Openings__c = 3;
        position.Hourly_Rate__c = 1000;
    }

    insert positions;

    List<Integer> hiringDays = new List<Integer>{
        120, 30, 90
    };

    List<Hiring__c> hirings = new List<Hiring__c>();

    for (Integer i = 0; i < positions.size(); i++) {

        hirings.add(new Hiring__c(
            Consultant__c = consultant.Id,
            Employer__c = employer.Id,
            Position__c = positions[i].Id,
            Hire_Date__c = Date.today().addDays(-hiringDays[i])
        ));
    }

    insert hirings;

    Test.startTest();

    Database.executeBatch(
        new CloseOldPositionsBatch(), 200
    );

    Test.stopTest();

    Map<Id, Position__c> results =
        new Map<Id, Position__c>([
            SELECT Id, Status__c
            FROM Position__c
            WHERE Employer__c = :employer.Id
        ]);

    System.assertEquals(
        'Closed',
        results.get(positions[0].Id).Status__c,
        'Position with hiring older than 90 days should close.'
    );

    System.assertEquals(
        'Open',
        results.get(positions[1].Id).Status__c,
        'Position with recent hiring should remain open.'
    );

    System.assertEquals(
        'Open',
        results.get(positions[2].Id).Status__c,
        'Position with hiring exactly 90 days ago should remain open.'
    );
}
}