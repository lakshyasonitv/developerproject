@isTest
public class EmployerSearchControllerTest {

    @isTest
    static void testPagination() {

        List<Account> accounts = new List<Account>();

        for (Integer i = 1; i <= 25; i++) {
            accounts.add(new Account(
                Name = 'Test Employer ' + i,
                Domain__c = 'IT',
                Industry = 'Technology',
                BillingCity = 'Jaipur'
            ));
        }

        insert accounts;

        Test.startTest();

        // First page
        Map<String, Object> firstPage =
            EmployerSearchController.searchEmployers(
                null, null, null, null, 1, 'Name', 'ASC'
            );

        // Last page
        Map<String, Object> lastPage =
            EmployerSearchController.searchEmployers(
                null, null, null, null, 3, 'Name', 'ASC'
            );

        Test.stopTest();

        System.assertEquals(
            25, firstPage.get('totalRecords'),
            'Total records should be 25'
        );

        System.assertEquals(
            3, firstPage.get('totalPages'),
            'There should be 3 pages'
        );

        System.assertEquals(
            10, ((List<SObject>) firstPage.get('records')).size(),
            'First page should contain 10 records'
        );

        System.assertEquals(
            5, ((List<SObject>) lastPage.get('records')).size(),
            'Last page should contain 5 records'
        );
    }

    @isTest
    static void testFiltersAndSorting() {

        insert new List<Account>{
            new Account(
                Name = 'Acme Alpha',
                Domain__c = 'IT',
                Industry = 'Technology',
                BillingCity = 'Jaipur'
            ),
            new Account(
                Name = 'Acme Beta',
                Domain__c = 'IT',
                Industry = 'Technology',
                BillingCity = 'Jaipur'
            ),
            new Account(
                Name = 'Finance Employer',
                Domain__c = 'Finance',
                Industry = 'Banking',
                BillingCity = 'Delhi'
            )
        };

        Test.startTest();

        Map<String, Object> result =
            EmployerSearchController.searchEmployers(
                'Acme', 'IT', 'Technology', 'Jaipur',
                1, 'Name', 'DESC'
            );

        Test.stopTest();

        List<SObject> records =
            (List<SObject>) result.get('records');

        System.assertEquals(
            2, records.size(),
            'Two employers should match the filters'
        );

        System.assertEquals(
            'Acme Beta', records[0].get('Name'),
            'Records should be sorted in descending order'
        );
    }

    @isTest
    static void testNoResults() {

        Test.startTest();

        Map<String, Object> result =
            EmployerSearchController.searchEmployers(
                'Nonexistent Employer', null, null, null,
                1, 'Name', 'ASC'
            );

        Test.stopTest();

        System.assertEquals(
            0, result.get('totalRecords'),
            'No employers should match'
        );

        System.assertEquals(
            0, result.get('totalPages'),
            'There should be no pages'
        );

        System.assertEquals(
            0, ((List<SObject>) result.get('records')).size(),
            'Record list should be empty'
        );
    }

    @isTest
    static void testInvalidPageAndSort() {

        insert new Account(Name = 'Test Employer');

        Test.startTest();

        Map<String, Object> result =
            EmployerSearchController.searchEmployers(
                null, null, null, null,
                -1, 'InvalidField', 'ASC'
            );

        Map<String, Object> lastPage =
            EmployerSearchController.searchEmployers(
                null, null, null, null,
                100, 'Name', 'ASC'
            );

        Test.stopTest();

        System.assertEquals(
            1, result.get('pageNumber'),
            'Invalid page should default to page 1'
        );

        System.assertEquals(
            1, lastPage.get('pageNumber'),
            'Page beyond the limit should return the last page'
        );
    }
}