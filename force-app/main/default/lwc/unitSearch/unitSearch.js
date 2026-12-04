import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import searchUnits from '@salesforce/apex/UnitSearchController.searchUnits';
import getFilterOptions from '@salesforce/apex/UnitSearchController.getFilterOptions';
import reserveUnit from '@salesforce/apex/UnitSearchController.reserveUnit';

const DEBOUNCE_MS = 300;

/**
 * Controller layer: holds the filter state, calls Apex (wire for search, imperative for reserve)
 * and opens the New Lease flow for the reserved unit.
 */
export default class UnitSearch extends LightningElement {
    @api recordId; // set on the Property record page only
    @api cardTitle = 'Find a Vacant Unit';

    city = '';
    unitType = '';
    minRent = 0;
    maxRent = 100000;

    cityOptions = [];
    typeOptions = [];
    rows = [];
    error;
    isLoading = true;
    busyUnitId;
    selectedUnit;

    wiredResult;
    filterTimer;

    @wire(getFilterOptions)
    wiredOptions({ data, error }) {
        if (data) {
            this.cityOptions = data.cities;
            this.typeOptions = data.unitTypes;
        } else if (error) {
            this.error = this.reduceError(error);
        }
    }

    @wire(searchUnits, {
        city: '$city',
        unitType: '$unitType',
        minRent: '$minRent',
        maxRent: '$maxRent',
        propertyId: '$propertyFilter'
    })
    wiredUnits(result) {
        this.wiredResult = result;
        const { data, error } = result;
        if (data) {
            this.rows = data.map((u) => ({
                ...u,
                propertyName: u.Property__r ? u.Property__r.Name : '',
                cityName: u.Property__r ? u.Property__r.City__c : '',
                rentLabel: this.formatRupees(u.Monthly_Rent__c),
                details: [u.Unit_Type__c, u.Area_Sq_Ft__c ? `${u.Area_Sq_Ft__c} sq ft` : null, u.Floor__c != null ? `Floor ${u.Floor__c}` : null, u.Furnishing__c]
                    .filter(Boolean)
                    .join(' · ')
            }));
            this.error = undefined;
            this.isLoading = false;
        } else if (error) {
            this.rows = [];
            this.error = this.reduceError(error);
            this.isLoading = false;
        }
    }

    // A wire never runs while a parameter is undefined, so send '' (all properties) when there is no record page.
    get propertyFilter() {
        return this.recordId ? this.recordId : '';
    }

    get units() {
        return this.rows.map((u) => ({ ...u, isBusy: u.Id === this.busyUnitId }));
    }

    get hasUnits() {
        return !this.isLoading && !this.error && this.units.length > 0;
    }

    get isEmpty() {
        return !this.isLoading && !this.error && this.units.length === 0;
    }

    get resultLabel() {
        const n = this.units.length;
        return n === 60 ? 'Showing the 60 cheapest matches' : `${n} vacant unit${n === 1 ? '' : 's'}`;
    }

    get rentRangeLabel() {
        return `${this.formatRupees(this.minRent)} – ${this.formatRupees(this.maxRent)}`;
    }

    get flowInputs() {
        return this.selectedUnit ? [{ name: 'recordId', type: 'String', value: this.selectedUnit.Id }] : [];
    }

    handleCity(event) {
        this.applyFilter(() => {
            this.city = event.detail.value;
        });
    }

    handleType(event) {
        this.applyFilter(() => {
            this.unitType = event.detail.value;
        });
    }

    handleMinRent(event) {
        const value = Number(event.target.value);
        this.applyFilter(() => {
            this.minRent = Math.min(value, this.maxRent);
        });
    }

    handleMaxRent(event) {
        const value = Number(event.target.value);
        this.applyFilter(() => {
            this.maxRent = Math.max(value, this.minRent);
        });
    }

    handleReset() {
        this.applyFilter(() => {
            this.city = '';
            this.unitType = '';
            this.minRent = 0;
            this.maxRent = 100000;
        });
    }

    applyFilter(change) {
        clearTimeout(this.filterTimer);
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this.filterTimer = setTimeout(() => {
            this.isLoading = true;
            change();
        }, DEBOUNCE_MS);
    }

    async handleStartLease(event) {
        const unitId = event.currentTarget.dataset.id;
        this.busyUnitId = unitId;
        try {
            const unit = await reserveUnit({ unitId });
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Unit reserved',
                    message: `${unit.Unit_Code__c} is reserved. Fill in the lease details below.`,
                    variant: 'success'
                })
            );
            this.selectedUnit = unit;
            await refreshApex(this.wiredResult);
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({ title: 'Could not reserve the unit', message: this.reduceError(error), variant: 'error' })
            );
        } finally {
            this.busyUnitId = undefined;
        }
    }

    handleFlowStatus(event) {
        if (event.detail.status === 'FINISHED' || event.detail.status === 'FINISHED_SCREEN') {
            this.dispatchEvent(new ShowToastEvent({ title: 'Lease saved', message: 'A Draft lease was created.', variant: 'success' }));
            this.selectedUnit = undefined;
        }
    }

    handleCloseFlow() {
        this.selectedUnit = undefined;
    }

    formatRupees(value) {
        if (value == null) {
            return '';
        }
        return new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 0 }).format(value);
    }

    reduceError(error) {
        if (!error) {
            return 'Unknown error';
        }
        if (Array.isArray(error.body)) {
            return error.body.map((e) => e.message).join(', ');
        }
        if (error.body && error.body.message) {
            return error.body.message;
        }
        return error.message || 'Unknown error';
    }
}
