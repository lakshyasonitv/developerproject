@isTest
public class OrderPortalServiceTest {

    // Create Account and Contact
    private static Contact createContact() {

        Account acc = new Account(
            Name = 'Test Employer'
        );
        insert acc;

        Contact con = new Contact(
            FirstName = 'Rahul',
            LastName = 'Sharma',
            Email = 'rahul@example.com',
            AccountId = acc.Id
        );
        insert con;

        return con;
    }

    // Create an existing portal User
    private static User createPortalUser(
        Contact con, Boolean isActive
    ) {

        Profile prof = [
            SELECT Id
            FROM Profile
            WHERE Name = 'Customer Community Login User'
            LIMIT 1
        ];

        User usr = new User(
            FirstName = con.FirstName,
            LastName = con.LastName,
            Email = con.Email,
            Username = con.Id + '@portal.example.com',
            Alias = 'rahul',
            CommunityNickname = 'Test' + con.Id,
            ContactId = con.Id,
            ProfileId = prof.Id,
            IsActive = true,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );

        System.runAs(new User(Id = UserInfo.getUserId())) {

            insert usr;

            if (!isActive) {
                usr.IsActive = false;
                update usr;
            }
        }

        return usr;
    }

    // Test 1: Create a new portal User
    @isTest
    static void testCreateUser() {

        Contact con = createContact();

        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = con.AccountId,
            StageName = 'Closed Won',
            CloseDate = Date.today()
        );
        insert opp;

        insert new OpportunityContactRole(
            OpportunityId = opp.Id,
            ContactId = con.Id,
            Role = 'Primary Support'
        );

        Order ord = new Order(
            AccountId = con.AccountId,
            OpportunityId = opp.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft'
        );
        insert ord;

        Order oldOrder = ord.clone(
            true, false, false, false
        );

        ord.Status = 'Shipped';

        Test.startTest();

        OrderPortalService.providePortalAccess(
            new List<Order>{ord},
            new Map<Id, Order>{ord.Id => oldOrder}
        );

        Test.stopTest();

        User usr = [
            SELECT Id, IsActive, ContactId, Profile.Name
            FROM User
            WHERE ContactId = :con.Id
        ];

        System.assertEquals(true, usr.IsActive);
        System.assertEquals(con.Id, usr.ContactId);

        System.assertEquals(
            'Customer Community Login User',
            usr.Profile.Name
        );
    }

    // Test 2: Activate an inactive User
    @isTest
    static void testActivateUser() {

        Contact con = createContact();

        User usr = createPortalUser(con, false);

        Test.startTest();

        System.enqueueJob(
            new OrderPortalQueueable(
                new Set<Id>{con.Id}
            )
        );

        Test.stopTest();

        User updatedUser = [
            SELECT Id, IsActive
            FROM User
            WHERE Id = :usr.Id
        ];

        System.assertEquals(
            true, updatedUser.IsActive,
            'Existing User should be activated.'
        );
    }

    // Test 3: Do nothing if User is already active
    @isTest
    static void testExistingActiveUser() {

        Contact con = createContact();

        User usr = createPortalUser(con, true);

        Test.startTest();

        System.enqueueJob(
            new OrderPortalQueueable(
                new Set<Id>{con.Id}
            )
        );

        Test.stopTest();

        List<User> users = [
            SELECT Id, IsActive
            FROM User
            WHERE ContactId = :con.Id
        ];

        System.assertEquals(
            1, users.size(),
            'Duplicate User should not be created.'
        );

        System.assertEquals(usr.Id, users[0].Id);
        System.assertEquals(true, users[0].IsActive);
    }
}