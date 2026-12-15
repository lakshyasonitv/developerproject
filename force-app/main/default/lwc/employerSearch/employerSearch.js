import { LightningElement } from 'lwc';
import searchEmployers from '@salesforce/apex/EmployerSearchController.searchEmployers';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class EmployerSearch extends NavigationMixin(LightningElement) {

    name = '';
    domain = '';
    industry = '';
    city = '';

    records = [];
    pageNumber = 1;
    totalPages = 0;
    totalRecords = 0;

    sortBy = 'Name';
    sortDirection = 'asc';
    isLoading = false;

    filters = {};

    domainOptions = [
        { label: 'All', value: '' },
        { label: 'IT', value: 'IT' },
        { label: 'Healthcare', value: 'Healthcare' },
        { label: 'Education', value: 'Education' },
        { label: 'Finance', value: 'Finance' }
    ];

    columns = [
        {
            label: 'Employer Name',
            fieldName: 'Name',
            type: 'button',
            sortable: true,
            typeAttributes: {
                label: { fieldName: 'Name' },
                name: 'view',
                variant: 'base'
            }
        },
        { label: 'Domain', fieldName: 'Domain__c', sortable: true },
        { label: 'Industry', fieldName: 'Industry', sortable: true },
        { label: 'Billing City', fieldName: 'BillingCity', sortable: true },
        { label: 'Open Positions', fieldName: 'Open_Positions__c', type: 'number', sortable: true }
    ];

    connectedCallback() {

        

        this.handleSearch();
    }

    handleChange(event) {
        this[event.target.name] = event.target.value;
    }

    handleSearch() {
        this.filters = {
            name: this.name,
            domain: this.domain,
            industry: this.industry,
            city: this.city
        };

        this.pageNumber = 1;
        this.loadRecords();
    }

    async loadRecords() {
        this.isLoading = true;

        try {
            const result = await searchEmployers({
                ...this.filters,
                pageNumber: this.pageNumber,
                sortBy: this.sortBy,
                sortDirection: this.sortDirection.toUpperCase()
            });

            

            this.records = result.records;
            this.pageNumber = result.pageNumber;
            this.totalPages = result.totalPages;
            this.totalRecords = result.totalRecords;

        } catch (error) {

           

            this.records = [];
            this.pageNumber = 0;
            this.totalPages = 0;
            this.totalRecords = 0;

            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: error.body?.message || 'Unable to load employers',
                variant: 'error'
            }));

        } finally {
            this.isLoading = false;
        }
    }

    handlePage(event) {
        const action = event.target.name;

        if (action === 'first') this.pageNumber = 1;
        if (action === 'previous') this.pageNumber--;
        if (action === 'next') this.pageNumber++;
        if (action === 'last') this.pageNumber = this.totalPages;

        this.loadRecords();
    }

    handleSort(event) {
        if (this.isLoading) return;

        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
        this.pageNumber = 1;

        this.loadRecords();
    }

    handleRowAction(event) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: event.detail.row.Id,
                objectApiName: 'Account',
                actionName: 'view'
            }
        });
    }

    get disablePrevious() {
        return this.isLoading || this.pageNumber <= 1;
    }

    get disableNext() {
        return this.isLoading || this.pageNumber >= this.totalPages;
    }
}