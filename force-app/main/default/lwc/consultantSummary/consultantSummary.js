import { LightningElement, api, wire } from 'lwc';
import getSummary from '@salesforce/apex/ConsultantSummaryController.getSummary';

export default class ConsultantSummary extends LightningElement {

    @api recordId;

    @api title = 'Consultant Summary';
    @api showHeader = false;
    @api columns = 2;
    @api fieldSetName = 'Consultant_Summary';

    fields = [];
    error;
    isLoading = true;

    @wire(getSummary, {
        recordId: '$recordId',
        fieldSetName: '$fieldSetName'
    })
    wiredSummary({ data, error }) {

        if (data) {

            this.fields = data.fields.map(field => ({
                apiName: field.apiName,
                label: field.label,
                value: field.apiName.split('.').reduce(
                    (record, name) => record?.[name],
                    data.record
                ) ?? '-'
            }));

            this.error = undefined;
            this.isLoading = false;

        } else if (error) {

            this.fields = [];
            this.error = error.body?.message || 'Unable to load summary';
            this.isLoading = false;
        }
    }

    get columnClass() {

        return `slds-col slds-size_1-of-${this.columns} slds-p-around_small`;
    }
}