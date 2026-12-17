import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import {
    MessageContext, publish, subscribe,
    unsubscribe, APPLICATION_SCOPE
} from 'lightning/messageService';

import REFRESH_CHANNEL from
    '@salesforce/messageChannel/AchievementRefresh__c';

import getTimeline from
    '@salesforce/apex/AchievementTimelineController.getTimeline';

const RATING_FIELDS = [
    { label: 'Technical Skill', name: 'Technical_Skill_Rating__c' },
    { label: 'Communication', name: 'Communication_Rating__c' },
    { label: 'Teamwork', name: 'Teamwork_Rating__c' },
    { label: 'Client Impact', name: 'Client_Impact_Rating__c' },
    { label: 'Overall Rating', name: 'Overall_Rating__c' }
];

export default class AchievementTimeline extends NavigationMixin(LightningElement) {

    @api recordId;
    @api title = 'Achievements';

    @api objectApiName;
    @api timelineObject = 'Achievement__c';
    @api recordTypeName = '';
    @api dateField = 'Date__c';

    @api headerFieldSet = 'Achievement_Header';
    @api scoresFieldSet = 'Achievement_Scores';
    @api detailsFieldSet = 'Achievement_Details';
    @api sortOrder = 'DESC';

    @api showYearlyAverages = false;
    @api showRatings = false;
    @api showAchievementCount = false;
    @api showNewAchievement = false;

    groups = [];
    activeYear;
    error;
    isLoading = true;
    wiredResult;

    showModal = false;
    isSaving = false;
    consultantId;
    selectedFeedbackId;
    subscription;

    @wire(MessageContext)
    messageContext;

    @wire(getTimeline, {
        recordId: '$recordId',
        objectApiName: '$timelineObject',
        recordTypeName: '$recordTypeName',
        dateField: '$dateField',
        headerFieldSet: '$headerFieldSet',
        scoresFieldSet: '$scoresFieldSet',
        detailsFieldSet: '$detailsFieldSet',
        sortOrder: '$sortOrder'
    })
    async wiredTimeline(result) {

        this.wiredResult = result;

        if (result.data) {
            try {
                await this.groupRecords(result.data);
                this.error = undefined;
            } catch (error) {
                this.groups = [];
                this.error = 'Unable to display records.';
            }

            this.isLoading = false;

        } else if (result.error) {
            this.groups = [];
            this.error = result.error.body?.message ||
                'Unable to load records.';
            this.isLoading = false;
        }
    }

    async groupRecords(data) {

        this.consultantId = data.consultantId;

        const groups = new Map();

        for (const record of data.records) {

            const year = record[this.dateField]?.substring(0, 4)
                || 'No Date';

            if (!groups.has(year)) {
                groups.set(year, []);
            }

            const url = await this[NavigationMixin.GenerateUrl]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: record.Id,
                    objectApiName: this.timelineObject,
                    actionName: 'view'
                }
            });

            groups.get(year).push({
                id: record.Id,
                url,

                header: this.getFields(record, data.headerFields),
                scores: this.getFields(record, data.scoresFields),
                details: this.getFields(record, data.detailsFields),

                hasHeader: data.headerFields.length > 0,
                hasScores: data.scoresFields.length > 0,

                ratings: RATING_FIELDS.slice(0, 4).map(field => ({
                    label: field.label,
                    value: record[field.name] ?? '-'
                })),

                ratingValues: RATING_FIELDS.map(
                    field => record[field.name]
                ),

                achievementCount:
                    data.achievementCounts?.[record.Id] || 0
            });
        }

        this.groups = Array.from(groups, ([year, records]) => ({
            year,
            label: `${year} (${records.length})`,
            records,

            averages: RATING_FIELDS.map((field, index) => ({
                label: field.label,
                value: this.getAverage(
                    records.map(record => record.ratingValues[index])
                )
            }))
        }));

        if (!groups.has(this.activeYear)) {
            this.activeYear = this.groups[0]?.year;
        }
    }

    getFields(record, fields) {

        return fields.map(field => ({
            apiName: field.apiName,
            label: field.label,
            helpText: field.helpText,
            value: field.apiName.split('.').reduce(
                (item, name) => item?.[name], record
            ) ?? '-',
            isName: field.apiName === 'Name'
        }));
    }

    getAverage(values) {

        values = values.filter(value => value != null);

        return values.length
            ? (values.reduce((sum, value) => sum + Number(value), 0)
                / values.length).toFixed(2)
            : '-';
    }

    handleSectionToggle(event) {
        this.activeYear = event.detail.openSections;
    }

    async handleRefresh() {

        if (!this.wiredResult) return;

        this.isLoading = true;

        try {
            await refreshApex(this.wiredResult);
        } catch (error) {
            this.error = 'Unable to refresh records.';
        } finally {
            this.isLoading = false;
        }
    }

    openModal(event) {
        this.selectedFeedbackId = event.currentTarget.dataset.id;
        this.showModal = true;
    }

    closeModal() {
        if (!this.isSaving) {
            this.showModal = false;
        }
    }

    handleSubmit(event) {

        event.preventDefault();

        if (this.isSaving) return;

        this.isSaving = true;

        const fields = event.detail.fields;

        fields.Consultant__c = this.consultantId;
        fields.Feedback__c = this.selectedFeedbackId;

        this.template.querySelector(
            'lightning-record-edit-form'
        ).submit(fields);
    }

    handleError() {
        this.isSaving = false;
    }

    async handleSuccess() {

        this.isSaving = false;
        this.closeModal();

        this.dispatchEvent(new ShowToastEvent({
            title: 'Success',
            message: 'Achievement created successfully.',
            variant: 'success'
        }));

        publish(this.messageContext, REFRESH_CHANNEL, {
            consultantId: this.consultantId
        });

        await this.handleRefresh();
    }

    renderedCallback() {

        if (!this.subscription && this.messageContext) {

            this.subscription = subscribe(
                this.messageContext,
                REFRESH_CHANNEL,
                message => {
                    if (message.consultantId === this.consultantId &&
                        this.timelineObject === 'Achievement__c') {
                        this.handleRefresh();
                    }
                },
                { scope: APPLICATION_SCOPE }
            );
        }
    }

    disconnectedCallback() {

        if (this.subscription) {
            unsubscribe(this.subscription);
            this.subscription = null;
        }
    }

    get hasRecords() {
        return this.groups.length > 0;
    }

    get showEmptyMessage() {
        return !this.isLoading && !this.error && !this.hasRecords;
    }
}