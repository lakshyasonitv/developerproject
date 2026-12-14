// 1. Create Account
Account acc = new Account(
    Name = 'HireDesk Integration Test'
);
insert acc;

// 2. Create Contact
Contact con = new Contact(
    FirstName = 'Rahul',
    LastName = 'Sharma',
    Email = 'rahul@example.com',
    AccountId = acc.Id
);
insert con;

// 3. Create Opportunity
Opportunity opp = new Opportunity(
    Name = 'HireDesk Purchase',
    AccountId = acc.Id,
    StageName = 'Closed Won',
    CloseDate = Date.today()
);
insert opp;

// 4. Assign Primary Support role
insert new OpportunityContactRole(
    OpportunityId = opp.Id,
    ContactId = con.Id,
    Role = 'Primary Support'
);

// 5. Create Software Product
Product2 prod = new Product2(
    Name = 'HireDesk Integration Product',
    ProductCode = 'HD-TEST',
    Family = 'Software',
    IsActive = true,
    POC__c = false
);
insert prod;

// 6. Get Standard Price Book
Pricebook2 pb = [
    SELECT Id
    FROM Pricebook2
    WHERE IsStandard = true
    LIMIT 1
];

// 7. Create Price Book Entry
PricebookEntry pbe = new PricebookEntry(
    Pricebook2Id = pb.Id,
    Product2Id = prod.Id,
    UnitPrice = 5000,
    IsActive = true
);
insert pbe;

// 8. Create Draft Order
Order ord = new Order(
    Name = 'HireDesk Integration Order',
    AccountId = acc.Id,
    OpportunityId = opp.Id,
    Pricebook2Id = pb.Id,
    EffectiveDate = Date.today(),
    Status = 'Draft'
);
insert ord;

// 9. Add 8 units
insert new OrderItem(
    OrderId = ord.Id,
    PricebookEntryId = pbe.Id,
    Quantity = 8,
    UnitPrice = 5000
);

// 10. Activate Order
ord.Status = 'Activated';
update ord;

// 11. Verify Assets
List<Asset> assets = [
    SELECT Id, Name, Status, Quantity
    FROM Asset
    WHERE Order__c = :ord.Id
];

System.assertEquals(8, assets.size());

System.debug('Assets Created: ' + assets.size());

// 12. Verify Entitlements
List<Entitlement> entitlements = [
    SELECT Id, Name, StartDate, EndDate
    FROM Entitlement
    WHERE AssetId IN :assets
];

System.assertEquals(8, entitlements.size());

for (Entitlement ent : entitlements) {
    System.assertEquals(
        ent.StartDate.addDays(365),
        ent.EndDate
    );
}

System.debug(
    'Entitlements Created: ' + entitlements.size()
);

// 13. Ship Order
ord.Status = 'Shipped';
ord.Ship_Date__c = Date.today();
update ord;

// 14. Verify shipped Assets
List<Asset> shippedAssets = [
    SELECT Id, Status, Actual_Ship_Date__c
    FROM Asset
    WHERE Order__c = :ord.Id
];

for (Asset ast : shippedAssets) {

    System.assertEquals('Shipped', ast.Status);

    System.assertEquals(
        Date.today(),
        ast.Actual_Ship_Date__c
    );
}

System.debug('Shipped Assets: ' + shippedAssets.size());

// 15. Verify Drip Campaign
Contact updatedContact = [
    SELECT Id, Drip_Campaign__c
    FROM Contact
    WHERE Id = :con.Id
];

System.assertEquals(
    true,
    updatedContact.Drip_Campaign__c
);

System.debug(
    'Drip Campaign: ' + updatedContact.Drip_Campaign__c
);

System.debug('Order ID: ' + ord.Id);
System.debug('Contact ID: ' + con.Id);

System.debug('INTEGRATION TEST PASSED');