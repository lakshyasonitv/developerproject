@isTest
public class OrderShippingServiceTest {

    @isTest
    static void testShipping() {

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Order ord = new Order(
            AccountId = acc.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft'
        );
        insert ord;

        Asset ast = new Asset(
            Name = 'Test Asset',
            AccountId = acc.Id,
            Order__c = ord.Id,
            Status = 'Purchased'
        );
        insert ast;

        // Simulate Order status change
        Order oldOrder = ord.clone(true, false, false, false);

        ord.Status = 'Shipped';
        ord.Ship_Date__c = Date.today().addDays(-1);

        Test.startTest();

        OrderShippingService.updateAssets(
            new List<Order>{ord},
            new Map<Id, Order>{ord.Id => oldOrder}
        );

        Test.stopTest();

        ast = [
            SELECT Status, Actual_Ship_Date__c
            FROM Asset
            WHERE Id = :ast.Id
        ];

        System.assertEquals(
            'Shipped', ast.Status,
            'Asset status should be Shipped.'
        );

        System.assertEquals(
            ord.Ship_Date__c, ast.Actual_Ship_Date__c,
            'Shipping dates should match.'
        );
    }

    @isTest
    static void testEmptyShipDate() {

        Account acc = new Account(Name = 'Test Employer');
        insert acc;

        Order ord = new Order(
            AccountId = acc.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft'
        );
        insert ord;

        Asset ast = new Asset(
            Name = 'Test Asset',
            AccountId = acc.Id,
            Order__c = ord.Id,
            Status = 'Purchased'
        );
        insert ast;

        Order oldOrder = ord.clone(true, false, false, false);

        ord.Status = 'Shipped';

        Test.startTest();

        OrderShippingService.updateAssets(
            new List<Order>{ord},
            new Map<Id, Order>{ord.Id => oldOrder}
        );

        Test.stopTest();

        ast = [
            SELECT Status, Actual_Ship_Date__c
            FROM Asset
            WHERE Id = :ast.Id
        ];

        System.assertEquals(
            'Shipped', ast.Status,
            'Asset status should be Shipped.'
        );

        System.assertEquals(
            Date.today(), ast.Actual_Ship_Date__c,
            'Ship Date should default to today.'
        );
    }
}