module MyModule::MeetupPlatform {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;
    use aptos_framework::timestamp;
    use std::vector;

    /// Struct representing a meetup event.
    struct Meetup has store, key {
        title: vector<u8>,        // Title of the meetup
        location: vector<u8>,     // Location of the meetup
        event_time: u64,          // Timestamp when the event occurs
        ticket_price: u64,        // Price per ticket in APT
        total_attendees: u64,     // Current number of registered attendees
        max_capacity: u64,        // Maximum number of attendees allowed
        organizer: address,       // Address of the event organizer
    }

    /// Struct to track user's meetup registrations.
    struct UserRegistrations has store, key {
        registered_meetups: vector<address>, // List of meetup addresses user is registered for
    }

    /// Function to create a new meetup event.
    public fun create_meetup(
        organizer: &signer, 
        title: vector<u8>, 
        location: vector<u8>, 
        event_time: u64, 
        ticket_price: u64, 
        max_capacity: u64
    ) {
        let organizer_addr = signer::address_of(organizer);
        let meetup = Meetup {
            title,
            location,
            event_time,
            ticket_price,
            total_attendees: 0,
            max_capacity,
            organizer: organizer_addr,
        };
        move_to(organizer, meetup);
    }

    /// Function for users to register for a meetup by paying the ticket price.
    public fun register_for_meetup(
        attendee: &signer, 
        meetup_organizer: address
    ) acquires Meetup, UserRegistrations {
        let attendee_addr = signer::address_of(attendee);
        let meetup = borrow_global_mut<Meetup>(meetup_organizer);
        
        // Check if meetup has capacity and hasn't started yet
        assert!(meetup.total_attendees < meetup.max_capacity, 1);
        assert!(timestamp::now_seconds() < meetup.event_time, 2);
        
        // Transfer ticket payment to organizer
        if (meetup.ticket_price > 0) {
            let payment = coin::withdraw<AptosCoin>(attendee, meetup.ticket_price);
            coin::deposit<AptosCoin>(meetup_organizer, payment);
        };
        
        // Update attendee count
        meetup.total_attendees = meetup.total_attendees + 1;
        
        // Track user registration
        if (!exists<UserRegistrations>(attendee_addr)) {
            let registrations = UserRegistrations {
                registered_meetups: vector::empty<address>(),
            };
            move_to(attendee, registrations);
        };
        
        let user_registrations = borrow_global_mut<UserRegistrations>(attendee_addr);
        vector::push_back(&mut user_registrations.registered_meetups, meetup_organizer);
    }
}