Consultant__c consultant = [
    SELECT Id
    FROM Consultant__c
    WHERE First_Name__c = 'Rahul'
    AND Last_Name__c = 'Verma'
    LIMIT 1
];

Account employer = [
    SELECT Id
    FROM Account
    WHERE Name = 'Burlington Textiles Corp of America'
    LIMIT 1
];

List<Position__c> positions = new List<Position__c>{
    new Position__c(
        Name = 'EX10 - Old Position',
        Status__c = 'Open'
    ),
    new Position__c(
        Name = 'EX10 - Recent Position',
        Status__c = 'Open'
    ),
    new Position__c(
        Name = 'EX10 - No Hiring',
        Status__c = 'Open'
    ),
    new Position__c(
        Name = 'EX10 - Filled Position',
        Status__c = 'Filled'
    ),
    new Position__c(
        Name = 'EX10 - Closed Position',
        Status__c = 'Closed'
    ),
    new Position__c(
        Name = 'EX10 - Boundary Position',
        Status__c = 'Open'
    )
};

for (Position__c position : positions) {
    position.Employer__c = employer.Id;
    position.Openings__c = 3;
    position.Hourly_Rate__c = 1000;
}

insert positions;

Map<Integer, Integer> hireDays = new Map<Integer, Integer>{
    0 => 120,
    1 => 30,
    3 => 120,
    4 => 120,
    5 => 90
};

List<Hiring__c> hirings = new List<Hiring__c>();

for (Integer index : hireDays.keySet()) {
    hirings.add(new Hiring__c(
        Consultant__c = consultant.Id,
        Employer__c = employer.Id,
        Position__c = positions[index].Id,
        Hire_Date__c = Date.today().addDays(-hireDays.get(index))
    ));
}

insert hirings;

System.debug('Positions Created: ' + positions.size());
System.debug('Hirings Created: ' + hirings.size());