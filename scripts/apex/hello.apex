Consultant__c consultant = [
    SELECT Id
    FROM Consultant__c
    WHERE First_Name__c = 'Rahul'
    AND Last_Name__c = 'Verma'
    LIMIT 1
];

Account employer = [
    SELECT Id, Open_Positions__c
    FROM Account
    WHERE Name = 'Burlington Textiles Corp of America'
    LIMIT 1
];

System.debug(
    'Initial Employer Openings: ' +
    employer.Open_Positions__c
);

Position__c position = new Position__c(
    Name = 'EX10 - Platform Event Test',
    Employer__c = employer.Id,
    Openings__c = 1,
    Status__c = 'Open',
    Hourly_Rate__c = 1000
);

insert position;

Hiring__c hiring = new Hiring__c(
    Consultant__c = consultant.Id,
    Employer__c = employer.Id,
    Position__c = position.Id,
    Hire_Date__c = Date.today()
);

insert hiring;

System.debug('Position ID: ' + position.Id);
System.debug('Hiring ID: ' + hiring.Id);