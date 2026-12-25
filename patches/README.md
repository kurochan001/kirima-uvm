# Kirima UVM patches

[日本語](README.ja.md) · [Development plan](../docs/development-plan.md) · [Third-party notices](../THIRD_PARTY_NOTICES.md)

This directory holds patches for [Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm).
[0001](0001-field-op-flags.patch) makes `uvm_field_op::set` report multiple operations even when COPY is absent. [Checks and results](../checks/README.md)

Apply [0002](0002-field-write-mask.patch) after 0001 to correct the byte enables and data alignment for individual field writes. [Checks and results](../checks/mask.md)

Apply [0003](0003-run-test-abort-order.patch) after 0002 to call the run-test `pre_abort` callbacks after the component hooks in `die`. [Checks and results](../checks/abort.md)

Apply [0004](0004-reg-fifo-construction.patch) after 0003 to make `uvm_reg_fifo` usable after `new` and correct its `write` and the expected value of a checked mirror. [Checks and results](../checks/fifo.md)

Apply [0005](0005-built-in-seq-virtual.patch) after 0004 to declare `uvm_reg_mem_built_in_seq` as an abstract class. Code that constructs it directly no longer compiles in the fix mode. [Checks and results](../checks/virtual.md)

Apply [0006](0006-access-seq-block-exclusion.patch) after 0005 to make `uvm_reg_mem_access_seq` skip the memories of a block that excludes register access tests. [Checks and results](../checks/exclude.md)

Apply [0007](0007-map-effective-width.patch) after 0006 to correct the effective bus width and the address translation of `uvm_reg_map`. [Checks and results](../checks/map.md)

Apply [0008](0008-big-endian-data.patch) after 0007 to keep big-endian bus data in value order and assemble reads in address order. An adapter that reversed the official data on a 64-bit big-endian bus receives different data in the fix mode. [Checks and results](../checks/endian.md)

Apply [0009](0009-sequence-library-accessors.patch) after 0001 to add the standard accessors of `uvm_sequence_library`. kirimasim does not elaborate the class, so the tests were checked with Verilator. [Checks and results](../checks/seq-api.md)

Apply [0010](0010-hdl-path-concat-methods.patch) after 0001 to add the constructor with a name, `set_slices` and `get_slices` of `uvm_hdl_path_concat`. [Checks and results](../checks/hdl-api.md)

Apply [0011](0011-active-policy-stack.patch) after 0001 to give each `uvm_object` the stack of active policies, which every policy then updates as it works on the object. [Checks and results](../checks/active-policy.md)

Apply [0012](0012-standard-declarations.patch) after 0001 to declare six items as the standard does, such as `uvm_time::set_default_time_resolution` and a public `uvm_mem::backdoor_read`. [Checks and results](../checks/decls.md)

Apply [0013](0013-abstract-classes.patch) after 0001 to make `uvm_vreg_cbs` a class that can be constructed and to keep only the pure virtual method of the standard in `uvm_resource_base`. [Checks and results](../checks/abstract.md)

Apply [0014](0014-unpack-enum-type.patch) after 0001 to make the type argument of `` `uvm_unpack_enum `` optional. [Checks and results](../checks/unpack-enum.md)

Apply [0015](0015-sequencer-interface-default.patch) after 0001 to default the item type of `uvm_sqr_if_base` to `uvm_sequence_item`. [Checks and results](../checks/sqr-if-default.md)

Apply [0016](0016-abstract-type-ids.patch) after 0001 to declare `type_id` in `uvm_transaction`, `uvm_report_server`, `uvm_subscriber` and `uvm_sequence`. [Checks and results](../checks/type-id.md)

Apply [0017](0017-predictor-bus-type.patch) after 0001 to let `uvm_reg_predictor` take a bus type without a registration of its own. [Checks and results](../checks/predictor-name.md)

Apply [0018](0018-printer-root-name.patch) after 0001 to print the full name of the first object by default. [Checks and results](../checks/root-name.md)

Apply [0019](0019-printer-radix-enabled.patch) after 0018, which changes the same file, to leave out radix strings when the printer's radix setting is disabled. [Checks and results](../checks/radix-enabled.md)

Apply [0020](0020-copier-default-name.patch) after 0001 to leave a `uvm_copier` constructed without a name unnamed. [Checks and results](../checks/copier-name.md)

Apply [0021](0021-callback-delete-null-queue.patch) after 0001 to warn instead of stopping when a callback is deleted from an object that never had callbacks. [Checks and results](../checks/cb-delete.md)

Apply [0022](0022-comparer-zero-message-limit.patch) after 0001 to print no miscompare message when the comparer's message limit is 0. [Checks and results](../checks/show-max.md)

Apply [0023](0023-printer-depth-above-maximum.patch) after 0019, which changes the same file, to print an object as a reference when the depth of active objects is already above the printer's maximum. [Checks and results](../checks/max-depth.md)

Apply [0024](0024-field-pack-enables-unpack.patch) after 0001 to unpack a field whose macro flags include `UVM_PACK`. [Checks and results](../checks/pack-pair.md)

Apply [0025](0025-packer-field-size-limit.patch) after 0001 to report an error when `pack_field` or `pack_field_int` is given a size above its limit. [Checks and results](../checks/pack-size.md)

Apply [0026](0026-record-int-field-route.patch) after 0001 to make `` `uvm_record_int `` call `record_field` for every size when attributes are disabled. [Checks and results](../checks/record-int.md)

Apply [0027](0027-policy-shallow-recursion.patch) after 0011, 0020, 0022 and 0023, which change the same files, to treat the object fields of an object entered with `UVM_SHALLOW` as references when printing, comparing, recording and copying. [Checks and results](../checks/shallow.md)

Apply [0028](0028-tr-database-link-after-free.patch) after 0001 to report an error instead of establishing a link to a freed recorder or stream. [Checks and results](../checks/link-freed.md)

Apply [0029](0029-queue-pop-empty-warning.patch) after 0001 to make `pop_front` and `pop_back` of an empty `uvm_queue` report a warning and return the default value. [Checks and results](../checks/queue-empty.md)

Apply [0030](0030-field-op-state-checks.patch) after 0001 to report an error from `get_op_name` before `set`, and to make `user_hook_enabled` return the user hook bit without an error before `set` and after `flush`. [Checks and results](../checks/field-op.md)

Apply [0031](0031-report-handler-reset-pairs.patch) after 0001 to make the reset of a report handler clear the settings for severity and ID pairs. [Checks and results](../checks/report-reset.md)

Apply [0032](0032-objection-objectors-held.patch) after 0001 to make `get_objectors` list only the objects that still hold an objection. [Checks and results](../checks/objectors.md)

Apply [0033](0033-heartbeat-restart-tracked.patch) after 0001 to let a running heartbeat restart with a null event and to count only the components that a heartbeat tracks. [Checks and results](../checks/heartbeat.md)

Apply [0034](0034-time-default-name.patch) after 0012, which changes the same file, to give `uvm_time` the default name `uvm_time`. [Checks and results](../checks/time-name.md)

Apply [0035](0035-global-report-verbosity.patch) after 0001 to give the package functions `uvm_report` and `uvm_report_warning` the default verbosity of the standard. [Checks and results](../checks/report-verbosity.md)

Apply [0036](0036-transaction-active-state.patch) after 0016, which changes the same file, to make a transaction active only between `begin_tr` and `end_tr` and to report an error when recording is switched while a transaction is accepted or begun. [Checks and results](../checks/tr-state.md)

Apply [0037](0037-factory-name-lookup.patch) after 0001 to report an error for an unknown type name in the creation methods of the factory, and to make `find_override_by_name` return the requested type when no override applies. [Checks and results](../checks/factory-name.md)

Apply [0038](0038-stream-uninitialized-warning.patch) after 0001 to warn on each query of a transaction stream that is not initialized. [Checks and results](../checks/stream-warn.md)

Apply [0039](0039-port-base-names-checks-index.patch) after 0001 to return the generic port type names, to let a `check_connection_relationships` setting of 0 turn off the connection check, and to make `set_default_index` select the implementation. [Checks and results](../checks/port-base.md)

Apply [0040](0040-resource-pool-lookups.patch) after 0001 to declare the lookups of `uvm_resource_pool` virtual and to warn when `lookup_name` finds no match. [Checks and results](../checks/pool-lookup.md)

Apply [0041](0041-component-free-stream.patch) after 0001 to make `free_tr_stream` delete the cached stream by its stream type name, so that `get_tr_stream` creates a new one. [Checks and results](../checks/free-stream.md)

Apply [0042](0042-fifo-peek-get-ap.patch) after 0001 to write the transactions that `uvm_tlm_fifo` returns from `peek` and `try_peek` to `get_ap`. [Checks and results](../checks/fifo-peek.md)

Apply [0043](0043-resource-pool-precedence.patch) after 0040, which changes the same file, to make `get_by_name` of `uvm_resource_pool` return the matching resource with the highest precedence. [Checks and results](../checks/pool-precedence.md)

Apply [0044](0044-field-real-radix.patch) after 0024, which changes the same file, to print real fields with the radix that their field macro selects. [Checks and results](../checks/real-radix.md)

Apply [0045](0045-domains-list-builtin.patch) after 0001 to make the list from `uvm_domain::get_domains` always contain the `common` and `uvm` domains. [Checks and results](../checks/domains-list.md)

Apply [0046](0046-callback-next-exhausted.patch) after 0022, which changes the same file, to make `uvm_callbacks::get_next` keep returning null after the last callback until `get_first` resets the iterator. [Checks and results](../checks/cb-next.md)

Apply [0047](0047-abstract-component-null-parent.patch) after 0001 to make `create_component` of `uvm_abstract_component_registry` report its error and return null when the parent is null. [Checks and results](../checks/abstract-parent.md)

Apply [0048](0048-core-phase-ready-limit.patch) after 0001 to make the default core service set and return the default limit of `ready_to_end` iterations of `uvm_phase`, and to make phases without their own limit use the current default. [Checks and results](../checks/phase-ready-limit.md)

Apply [0049](0049-root-end-of-elaboration-guard.patch) after 0001 to make the root check for errors at the start of its own `end_of_elaboration_phase`, after that of every component, instead of in `phase_started`. [Checks and results](../checks/root-guard.md)

Apply [0050](0050-phase-find-own-node.patch) after 0048, which changes the same file, to make `find` of a phase node return that node when it is asked for the implementation of the node. [Checks and results](../checks/phase-find.md)

Apply [0051](0051-phase-wait-uninitialized.patch) after 0050, which changes the same file, to make `UVM_EQ` and `UVM_NE` of `wait_for_state` compare with `UVM_PHASE_UNINITIALIZED`, which is 0. [Checks and results](../checks/phase-wait.md)

Apply [0052](0052-objection-skipped-totals.patch) after 0032, which changes the same file, to make the totals of the objects between the source and the top count the objections of their descendants when the propagation mode is 0. [Checks and results](../checks/objection-totals.md)

Apply [0053](0053-transaction-begin-record.patch) after 0016 and 0036, which change the same file, to make `begin_tr` record the transaction right after opening its recorder. [Checks and results](../checks/tr-begin-record.md)

Apply [0054](0054-tlm2-nested-passthrough-backward.patch) after 0001 to connect the backward exports of nested nonblocking passthrough initiator sockets in the direction of the backward calls. [Checks and results](../checks/tlm2-pt-bw.md)

Apply [0055](0055-phase-ready-to-end-threads.patch) after 0001 to keep the threads spawned in `phase_ready_to_end` running after the phase ends. [Checks and results](../checks/phase-rte-threads.md)

Apply [0056](0056-start-item-argument-errors.patch) after 0001 to make `start_item` report a null item, a sequence and a missing sequencer as errors instead of fatal messages. [Checks and results](../checks/start-item-error.md)

Apply [0057](0057-finish-item-argument-checks.patch) after 0056, which changes the same file, to make `finish_item` report a null item, a sequence and a missing sequencer as errors and return before `mid_do`. [Checks and results](../checks/finish-item-check.md)

Apply [0058](0058-finish-item-sequence-calls.patch) after 0057, which changes the same file, to make `finish_item` call `send_request` and `wait_for_item_done` of the sequence with the transaction id of the item. [Checks and results](../checks/finish-item-calls.md)

Apply [0059](0059-sequence-kill-post-hooks.patch) after 0058, which changes the same file, to make a killed sequence call the `post_body` and `post_start` hooks that it has not begun. [Checks and results](../checks/kill-post-hooks.md)

Apply [0060](0060-response-report-default.patch) after 0059, which changes the same file, to make sequences report response queue overflows by default. [Checks and results](../checks/response-report-default.md)

Apply [0061](0061-response-depth-check.patch) after 0060, which changes the same file, to make `set_response_queue_depth` report a depth below the number of queued responses. [Checks and results](../checks/response-depth-check.md)

Apply [0062](0062-stop-sequences-objection.patch) after 0001 to make `stop_sequences` drop the automatic phase objection of each sequence that it kills. [Checks and results](../checks/stop-seq-objection.md)

Apply [0063](0063-push-sequencer-item-done.patch) after 0001 to make the push sequencer take each item out of its request FIFO when the put on `req_port` returns. [Checks and results](../checks/push-sqr-done.md)

Apply [0064](0064-user-arbitration-one-sequence.patch) after 0062, which changes the same file, to make user arbitration call `user_priority_arbitration` when only one sequence is available. [Checks and results](../checks/arb-user-one.md)

Apply [0065](0065-sequence-item-depth.patch) after 0001 to make `get_depth` follow the current parent until `set_depth` is called. [Checks and results](../checks/seq-depth.md)

Apply [0066](0066-sequence-item-report-filter.patch) after 0065, which changes the same file, to make the report methods of a sequence item check `uvm_report_enabled` for every severity. [Checks and results](../checks/item-report-filter.md)

Apply [0067](0067-try-next-item-reset.patch) after 0001 to make `try_next_item` clear its pending-item flags when the selected sequence ended and no other sequence is waiting. [Checks and results](../checks/try-next-reset.md)

Apply [0068](0068-memory-location-offset.patch) after 0012, which changes the same file, to make `uvm_mem::get_offset` add the address units of the given location in the map. [Checks and results](../checks/mem-location-offset.md)

Apply [0069](0069-register-field-by-name.patch) after 0001 to make `uvm_reg::get_field_by_name` find the fields of the register before the model is locked. [Checks and results](../checks/reg-field-by-name.md)

Apply [0070](0070-coverage-previous-models.patch) after 0068 and 0069, which change the same files, to make `set_coverage` of blocks, registers and memories return the models that were on before the call. [Checks and results](../checks/coverage-previous.md)

Apply [0071](0071-rights-unmapped.patch) after 0070 and 0013, which change the same files, to make `get_rights` of memories warn, and that of virtual registers report an error, for a map that does not hold the memory. [Checks and results](../checks/rights-unmapped.md)

Apply [0072](0072-memory-sequence-names.patch) after 0001 to give the single-memory access and walk sequences the default names of the standard. [Checks and results](../checks/mem-seq-names.md)

Apply [0073](0073-memory-walk-exclusion.patch) after 0072, which changes the same file, to make `uvm_mem_walk_seq` skip a block excluded with `NO_MEM_WALK_TEST`. [Checks and results](../checks/mem-walk-exclude.md)

Apply [0074](0074-register-item-index.patch) after 0001 to make `set_value` and `get_value` of `uvm_reg_item` warn about an index outside the values, without growing the array. [Checks and results](../checks/reg-item-index.md)

Apply [0075](0075-tlm-bus2reg-bytes.patch) after 0001 to make `bus2reg` of `uvm_reg_tlm_adapter` convert only the data length, enable every byte without byte enables, and repeat a short byte enable pattern. [Checks and results](../checks/tlm-bus2reg-bytes.md)

Apply [0076](0076-vreg-byte-width.patch) after 0071, which changes the same file, to make `uvm_vreg::get_n_bytes` a multiple of the bytes of a memory location. [Checks and results](../checks/vreg-n-bytes.md)

Apply [0077](0077-vreg-region.patch) after 0076, which changes the same file, to record a virtual register array in its memory region, keep the memory manager from releasing that region, and let `implement` without a memory resize the array in place. [Checks and results](../checks/vreg-region.md)

Apply [0078](0078-block-map-by-name.patch) after 0070, which changes the same file, to make `uvm_reg_block::get_map_by_name` find the maps of sub-blocks. [Checks and results](../checks/block-map-by-name.md)

Apply [0079](0079-hdl-default-inherit.patch) after 0078, which changes the same file, to make blocks and register files inherit the default design abstraction of their ancestors. [Checks and results](../checks/hdl-default-inherit.md)

Apply [0080](0080-reg-hook-order.patch) after 0070, which changes the same file, to call the `pre_write` and `pre_read` hooks of a register before those of its fields. [Checks and results](../checks/reg-hook-order.md)

Apply [0081](0081-hook-map.patch) after 0080 and 0071, which change the same files, to use the address map that a pre hook sets for a frontdoor access. [Checks and results](../checks/hook-map.md)

Apply [0082](0082-memory-post-write-order.patch) after 0081, which changes the same file, to call `post_write` of a memory after its callbacks. [Checks and results](../checks/mem-post-write-order.md)

Apply [0083](0083-memory-sample-count.patch) after 0082, which changes the same file, to sample only the locations of a memory access. [Checks and results](../checks/mem-sample-count.md)

Apply [0084](0084-backdoor-inherit.patch) after 0083 and 0081, which change the same files, to keep `get_backdoor` from storing an inherited backdoor in the register or the memory. [Checks and results](../checks/backdoor-inherit.md)

Apply [0085](0085-backdoor-read-predict.patch) after 0084, which changes the same file, to predict the mirror from the value that a backdoor read leaves in the design. [Checks and results](../checks/backdoor-read-predict.md)

Apply [0086](0086-backdoor-codec.patch) after 0001 to use the values that the `encode` and `decode` callbacks of a user backdoor return. [Checks and results](../checks/backdoor-codec.md)

Apply [0087](0087-vreg-field-post-order.patch) after 0001 to call the post methods of a virtual field after its callbacks. [Checks and results](../checks/vreg-field-post-order.md)

Apply [0088](0088-predictor-target.patch) after 0017, which changes the same file, to sample and predict the register that `pre_predict` selects. [Checks and results](../checks/predictor-target.md)

Apply [0089](0089-memory-bus-kind.patch) after 0008, which changes the same file, to give the bus operations of a memory burst the kind READ or WRITE. [Checks and results](../checks/mem-bus-kind.md)

Apply [0090](0090-bus-partial-bits.patch) after 0089, which changes the same file, to count only the bits of the register or the memory location in `n_bits` of a bus operation. [Checks and results](../checks/bus-partial-bits.md)

Apply [0091](0091-predictor-byte-enables.patch) after 0088, which changes the same file, to predict a wide register with the byte enables of each bus operation. [Checks and results](../checks/predictor-byte-enables.md)

Apply [0092](0092-memory-manager-policy.patch) after 0077, which changes the same file, to make the memory manager follow its allocation mode and locality. [Checks and results](../checks/mam-policy.md)

Apply [0093](0093-field-byte-lanes.patch) after 0002, 0008 and 0090, which change the same file, to access a field alone when it shares no byte with another field. [Checks and results](../checks/field-byte-lanes.md)

Apply [0094](0094-event-waiters.patch) to keep the processes that a reset of an event does not activate. [Checks and results](../checks/event-waiters.md)

Apply [0095](0095-glob-plus.patch) to match one or more characters with `+` when UVM runs without DPI. [Checks and results](../checks/glob-plus.md)

Apply [0096](0096-flush-settings.patch) after 0011, 0019, 0020, 0022, 0023, 0027 and 0043, which change the same files, to restore the settings of policies when the user calls `flush`. [Checks and results](../checks/flush-settings.md)

Apply [0097](0097-printer-columns.patch) after 0096, which changes the same files, to print types and sizes in tree and line printers. [Checks and results](../checks/printer-columns.md)

Apply [0098](0098-config-op.patch) after 0041, which changes the same file, to execute a set operation for each configuration setting. [Checks and results](../checks/config-op.md)

Apply [0099](0099-component-rename.patch) after 0098, which changes the same file, to let `set_name` rename a component. [Checks and results](../checks/component-rename.md)

Apply [0100](0100-core-service-base.patch) after 0048, which changes the same file, to accept core services that implement only the methods of the standard. [Checks and results](../checks/core-service-base.md)

Apply [0101](0101-record-counts.patch) after 0028 and 0038, which change the same files, to return the number of streams and recorders. [Checks and results](../checks/record-counts.md)

Apply [0102](0102-printed-names.patch) after 0012, 0062 and 0064, which change the same files, to add two names that the standard prints. [Checks and results](../checks/printed-names.md)

Apply [0103](0103-event-cb-mode.patch) after 0094, which changes the same file, to skip the disabled callbacks of an event. [Checks and results](../checks/event-cb-mode.md)

Apply [0104](0104-mem-map-access.patch) after 0012, 0068, 0070, 0071 and 0081 to 0084, which change the same file, to apply the rights of the map to a memory in one address map. [Checks and results](../checks/mem-map-access.md)

Apply [0105](0105-region-end.patch) after 0077 and 0092, which change the same file, to reject the first offset after a memory region. [Checks and results](../checks/region-end.md)

Apply [0106](0106-predictor-status.patch) after 0017, 0088 and 0091, which change the same file, to keep the status of every bus word in the predictor. [Checks and results](../checks/predictor-status.md)

Apply [0107](0107-relevant-limit.patch) after 0062, 0064 and 0102, which change the same file, to count every `wait_for_relevant` call of a time step. [Checks and results](../checks/relevant-limit.md)

Apply [0108](0108-test-seq-skips.patch) after 0072, which changes the same file, to follow the standard in what the register sequences skip. [Checks and results](../checks/test-seq-skips.md)

Apply [0109](0109-hdl-ancestors.patch) after 0012, 0068 to 0071, 0078 to 0085 and 0104, which change the same files, to use the default design abstraction of each ancestor block. [Checks and results](../checks/hdl-ancestors.md)

Apply [0110](0110-payload-setters.patch) to unpack a generic payload through its setters. [Checks and results](../checks/payload-setters.md)

Apply [0111](0111-none-verbosity.patch) to issue reports with the verbosity `UVM_NONE` always. [Checks and results](../checks/none-verbosity.md)

Apply [0112](0112-root-sequence.patch) after 0065 and 0066, which change the same file, to return a sequence without a parent as its own root. [Checks and results](../checks/root-sequence.md)

Apply [0113](0113-packer-capacity.patch) after 0025, which changes the same file, to give the packer all the bits that the standard promises. [Checks and results](../checks/packer-capacity.md)

Apply [0114](0114-frontdoor-clear.patch) after 0069, 0070, 0080, 0081, 0084, 0085 and 0109, which change the same file, to remove the frontdoor of a register with null. [Checks and results](../checks/frontdoor-clear.md)

Apply [0115](0115-phase-schedule-find.patch) after 0048, 0050 and 0051, which change the same file, to search the schedule of the phase first. [Checks and results](../checks/phase-schedule-find.md)

Apply [0116](0116-lock-order.patch) after 0062 to 0064, 0067, 0102 and 0107, which change the same files, to grant locks in the order of requests. [Checks and results](../checks/lock-order.md)

Apply [0117](0117-event-pool-defaults.patch) to show the events `begin`, `accept` and `end` in every event pool. [Checks and results](../checks/event-pool-defaults.md)

Apply [0118](0118-oneway-hash.patch) to compute `uvm_oneway_hash` from a table. [Checks and results](../checks/fast-functions.md)

Apply [0119](0119-glob-match.patch) after 0095, whose macro it moves, to compare the start of an expression at once in `uvm_re_match` without DPI. [Checks and results](../checks/fast-functions.md)

Apply [0120](0120-packer-words.patch) after 0025, which changes the same file, to pack and unpack up to 64 bits at once. [Checks and results](../checks/fast-functions.md)

Apply [0121](0121-port-list.patch) after 0039, which changes the same file, to keep the implementations behind a port in a list, which speeds up writes to several subscribers. [Checks and results](../checks/fast-state.md)

Apply [0122](0122-lock-scan.patch) after 0116, which changes the same file, to leave `grant_queued_locks` at once when no lock is requested. [Checks and results](../checks/fast-state.md)

Apply [0123](0123-callback-list.patch) after 0021 and 0046, which change the same file, to leave `get_all` at once when there are no callbacks. [Checks and results](../checks/fast-state.md)

Apply [0124](0124-phase-domain.patch) after 0048, 0050, 0051 and 0115, which change the same file, to keep the domain of a phase instead of walking up to it on every call. [Checks and results](../checks/fast-state.md)

Apply [0125](0125-resource-set.patch) after 0013, 0040, 0043, 0096 and 0097, which change the same files, to add a new resource to the pool without searching the resources of the same name. [Checks and results](../checks/fast-state.md)

Apply [0126](0126-override-scan.patch) after 0037, which changes the same file, to skip factory overrides that differ in type and name without a call. [Checks and results](../checks/fast-state.md)

Apply [0127](0127-packer-arrays.patch) after 0120, whose macros it uses, to pack arrays, wide fields, strings and whole streams in words of 64 bits. [Checks and results](../checks/fast-functions.md)

Apply [0128](0128-sequence-library-static.patch) after 0009, which changes the same file, to give subtypes of a sequence library their registered sequences and to remove a static type from every instance. [Checks and results](../checks/seq-lib.md)

Apply [0129](0129-sequence-library-index.patch) after 0009 and 0128, which change the same file, to constrain the index variables of a sequence library to the registered sequences. [Checks and results](../checks/seq-lib.md)

Apply [0130](0130-sequence-library-no-sequencer.patch) after 0009, 0128 and 0129, which change the same file, to run a sequence library without a sequencer. [Checks and results](../checks/seq-lib.md)

Apply [0131](0131-default-sequence-error.patch) after 0062, 0064, 0102, 0107, 0116 and 0122, which change the same file, to report an error for a default sequence that is not a sequence. [Checks and results](../checks/setting-reports.md)

Apply [0132](0132-hdl-paths-warning.patch) to warn once about an HDL path that cannot be accessed, without reading the paths. [Checks and results](../checks/hdl-paths.md)

Apply [0133](0133-quit-count-warning.patch) after 0016, which changes the same file, to warn about a change of a fixed quit count. [Checks and results](../checks/setting-reports.md)

Apply [0134](0134-glob-literal.patch) after 0095 and 0119, which change the same files, to take every character except `*`, `+` and `?` literally in the simplified notation. [Checks and results](../checks/glob-literal.md)

Apply [0135](0135-config-field-expression.patch) after 0013 and 0125, which change the same files, to find settings whose field name is an expression. [Checks and results](../checks/config-field.md)

0118 to 0127 are performance patches. They replace official code in both modes
and have no macro.

0001 to 0117 and 0128 to 0135 are fix patches. Without a macro they compile the
official code, so a build is in the compatible mode. Define `KIRIMA_UVM_FIX_ALL`
for every fix, or one of `KIRIMA_UVM_FIX_FLAGS`, `KIRIMA_UVM_FIX_MASK`,
`KIRIMA_UVM_FIX_ABORT`, `KIRIMA_UVM_FIX_FIFO`, `KIRIMA_UVM_FIX_VIRTUAL`,
`KIRIMA_UVM_FIX_EXCLUDE`, `KIRIMA_UVM_FIX_MAP`, `KIRIMA_UVM_FIX_ENDIAN`,
`KIRIMA_UVM_FIX_SEQ_API`, `KIRIMA_UVM_FIX_HDL_API`, `KIRIMA_UVM_FIX_ACTIVE_POLICY`,
`KIRIMA_UVM_FIX_DECLS`, `KIRIMA_UVM_FIX_ABSTRACT`, `KIRIMA_UVM_FIX_UNPACK_ENUM`,
`KIRIMA_UVM_FIX_SQR_IF_DEFAULT`, `KIRIMA_UVM_FIX_TYPE_ID`,
`KIRIMA_UVM_FIX_PREDICTOR_NAME`, `KIRIMA_UVM_FIX_ROOT_NAME`,
`KIRIMA_UVM_FIX_RADIX_ENABLED`, `KIRIMA_UVM_FIX_COPIER_NAME`,
`KIRIMA_UVM_FIX_CB_DELETE`, `KIRIMA_UVM_FIX_SHOW_MAX`,
`KIRIMA_UVM_FIX_MAX_DEPTH`, `KIRIMA_UVM_FIX_PACK_PAIR`,
`KIRIMA_UVM_FIX_PACK_SIZE`, `KIRIMA_UVM_FIX_RECORD_INT`,
`KIRIMA_UVM_FIX_SHALLOW`, `KIRIMA_UVM_FIX_LINK_FREED`,
`KIRIMA_UVM_FIX_QUEUE_EMPTY`, `KIRIMA_UVM_FIX_FIELD_OP`,
`KIRIMA_UVM_FIX_REPORT_RESET`, `KIRIMA_UVM_FIX_OBJECTORS`,
`KIRIMA_UVM_FIX_HEARTBEAT`, `KIRIMA_UVM_FIX_TIME_NAME`,
`KIRIMA_UVM_FIX_REPORT_VERBOSITY`, `KIRIMA_UVM_FIX_TR_STATE`,
`KIRIMA_UVM_FIX_FACTORY_NAME`, `KIRIMA_UVM_FIX_STREAM_WARN`,
`KIRIMA_UVM_FIX_PORT_BASE`, `KIRIMA_UVM_FIX_POOL_LOOKUP`,
`KIRIMA_UVM_FIX_FREE_STREAM`, `KIRIMA_UVM_FIX_FIFO_PEEK`,
`KIRIMA_UVM_FIX_POOL_PRECEDENCE`, `KIRIMA_UVM_FIX_REAL_RADIX`,
`KIRIMA_UVM_FIX_DOMAINS_LIST`, `KIRIMA_UVM_FIX_CB_NEXT`,
`KIRIMA_UVM_FIX_ABSTRACT_PARENT`, `KIRIMA_UVM_FIX_PHASE_READY_LIMIT`,
`KIRIMA_UVM_FIX_ROOT_GUARD`, `KIRIMA_UVM_FIX_PHASE_FIND`,
`KIRIMA_UVM_FIX_PHASE_WAIT`, `KIRIMA_UVM_FIX_OBJECTION_TOTALS`,
`KIRIMA_UVM_FIX_TR_BEGIN_RECORD`, `KIRIMA_UVM_FIX_TLM2_PT_BW`,
`KIRIMA_UVM_FIX_PHASE_RTE_THREADS`, `KIRIMA_UVM_FIX_START_ITEM_ERROR`,
`KIRIMA_UVM_FIX_FINISH_ITEM_CHECK`, `KIRIMA_UVM_FIX_FINISH_ITEM_CALLS`,
`KIRIMA_UVM_FIX_KILL_POST_HOOKS`, `KIRIMA_UVM_FIX_RESPONSE_REPORT_DEFAULT`,
`KIRIMA_UVM_FIX_RESPONSE_DEPTH_CHECK`, `KIRIMA_UVM_FIX_STOP_SEQ_OBJECTION`,
`KIRIMA_UVM_FIX_PUSH_SQR_DONE`, `KIRIMA_UVM_FIX_ARB_USER_ONE`,
`KIRIMA_UVM_FIX_SEQ_DEPTH`, `KIRIMA_UVM_FIX_ITEM_REPORT_FILTER`,
`KIRIMA_UVM_FIX_TRY_NEXT_RESET`, `KIRIMA_UVM_FIX_MEM_LOCATION_OFFSET`,
`KIRIMA_UVM_FIX_REG_FIELD_BY_NAME`, `KIRIMA_UVM_FIX_COVERAGE_PREVIOUS`,
`KIRIMA_UVM_FIX_RIGHTS_UNMAPPED`, `KIRIMA_UVM_FIX_MEM_SEQ_NAMES`,
`KIRIMA_UVM_FIX_MEM_WALK_EXCLUDE`, `KIRIMA_UVM_FIX_REG_ITEM_INDEX`,
`KIRIMA_UVM_FIX_TLM_BUS2REG_BYTES`, `KIRIMA_UVM_FIX_VREG_N_BYTES`,
`KIRIMA_UVM_FIX_VREG_REGION`, `KIRIMA_UVM_FIX_BLOCK_MAP_BY_NAME`,
`KIRIMA_UVM_FIX_HDL_DEFAULT_INHERIT`, `KIRIMA_UVM_FIX_REG_HOOK_ORDER`,
`KIRIMA_UVM_FIX_HOOK_MAP`, `KIRIMA_UVM_FIX_MEM_POST_WRITE_ORDER`,
`KIRIMA_UVM_FIX_MEM_SAMPLE_COUNT`, `KIRIMA_UVM_FIX_BACKDOOR_INHERIT`,
`KIRIMA_UVM_FIX_BACKDOOR_READ_PREDICT`, `KIRIMA_UVM_FIX_BACKDOOR_CODEC`,
`KIRIMA_UVM_FIX_VREG_FIELD_POST_ORDER`, `KIRIMA_UVM_FIX_PREDICTOR_TARGET`,
`KIRIMA_UVM_FIX_MEM_BUS_KIND`, `KIRIMA_UVM_FIX_BUS_PARTIAL_BITS`,
`KIRIMA_UVM_FIX_PREDICTOR_BYTE_ENABLES`, `KIRIMA_UVM_FIX_MAM_POLICY`,
`KIRIMA_UVM_FIX_FIELD_BYTE_LANES`, `KIRIMA_UVM_FIX_EVENT_WAITERS`,
`KIRIMA_UVM_FIX_GLOB_PLUS`, `KIRIMA_UVM_FIX_FLUSH_SETTINGS`,
`KIRIMA_UVM_FIX_PRINTER_COLUMNS`, `KIRIMA_UVM_FIX_CONFIG_OP`,
`KIRIMA_UVM_FIX_COMPONENT_RENAME`, `KIRIMA_UVM_FIX_CORE_SERVICE_BASE`,
`KIRIMA_UVM_FIX_RECORD_COUNTS`, `KIRIMA_UVM_FIX_PRINTED_NAMES`,
`KIRIMA_UVM_FIX_EVENT_CB_MODE`, `KIRIMA_UVM_FIX_MEM_MAP_ACCESS`,
`KIRIMA_UVM_FIX_REGION_END`, `KIRIMA_UVM_FIX_PREDICTOR_STATUS`,
`KIRIMA_UVM_FIX_RELEVANT_LIMIT`, `KIRIMA_UVM_FIX_TEST_SEQ_SKIPS`,
`KIRIMA_UVM_FIX_HDL_ANCESTORS`, `KIRIMA_UVM_FIX_PAYLOAD_SETTERS`,
`KIRIMA_UVM_FIX_NONE_VERBOSITY`, `KIRIMA_UVM_FIX_ROOT_SEQUENCE`,
`KIRIMA_UVM_FIX_PACKER_CAPACITY`, `KIRIMA_UVM_FIX_FRONTDOOR_CLEAR`,
`KIRIMA_UVM_FIX_PHASE_SCHEDULE_FIND`, `KIRIMA_UVM_FIX_LOCK_ORDER`,
`KIRIMA_UVM_FIX_EVENT_POOL_DEFAULTS`,
`KIRIMA_UVM_FIX_SEQ_LIB_STATIC`, `KIRIMA_UVM_FIX_SEQ_LIB_INDEX`,
`KIRIMA_UVM_FIX_SEQ_LIB_NO_SEQUENCER`, `KIRIMA_UVM_FIX_DEFAULT_SEQ_ERROR`,
`KIRIMA_UVM_FIX_HDL_PATHS_WARNING`, `KIRIMA_UVM_FIX_QUIT_COUNT_WARNING`,
`KIRIMA_UVM_FIX_GLOB_LITERAL` and
`KIRIMA_UVM_FIX_CONFIG_FIELD`. Pass `+define+` on the command line, or
let [`prepare_build.py`](../tools/prepare_build.py) write the definitions into
`src/kirima/mode.svh` for the suite's runners:

```sh
python3 tools/prepare_build.py "$SUITE" compat patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch
python3 tools/prepare_build.py --mode fix "$SUITE" fix patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch
python3 tools/prepare_build.py --mode fix --fix FLAGS "$SUITE" flags patches/0001-field-op-flags.patch
```

The lock records the mode and the macros. Every build must keep the line of each
message, which the tool checks with [`check_lines.py`](../tools/check_lines.py).

## License

| Lines | License |
|---|---|
| From the official release, including removed and context lines | `Apache-2.0`, without the LLVM exception |
| Added by Kirima UVM | The [project license](../LICENSE) (`Apache-2.0 WITH LLVM-exception`) |

[LICENSE.txt](LICENSE.txt) and [NOTICE.txt](NOTICE.txt) are unmodified copies from the official archive.

## Patch kinds

| Kind | Behavior | How it is written | Modes |
|---|---|---|---|
| Performance patch | Same as the official release, including output, random results and execution order | Replaces official code | Compatible and fix modes |
| Fix patch | Changed to follow the standard | Wraps the change in `` `ifdef KIRIMA_UVM_FIX_<task> `` and keeps the official code when the macro is undefined | Fix mode only |

The [development plan](../docs/development-plan.md#patch-kinds-and-mode-selection) gives the acceptance criteria.

### How a fix patch keeps the official code

A fix patch adds `src/kirima/fix_<task>.svh`, where `` `ifdef `` chooses
between macros for the corrected code and macros that expand to the official
code. `KIRIMA_UVM_FIX_ALL` also sets the task's macro there. The official file
includes that file on an existing blank or comment line and calls the macros
in place of the original expressions or statements. Without the macro the
compiled code is the official code, and every line keeps its number.
[0002](0002-field-write-mask.patch) shows how to add a statement on a blank
line. A replaced line must not contain a message macro. 0001 also adds
`src/kirima/mode.svh`, which every fix file includes, so later fix patches
need 0001.

## Writing a patch

- Use one file per change, numbered in the order of application, such as `0001-<summary>.patch`. Both kinds share one sequence. Never mix a behavior correction and an optimization in one patch.
- Before the diff, state the kind (`Kind: fix` or `Kind: performance`), the macro for a fix patch (`Macro:`), the clause or the operation sped up, test IDs, compatibility impact, how the lines are kept (`Lines:`), related upstream report, conditions for removal and the licenses in the table above.
- For a performance patch, state how it was shown to match the official release, such as equivalence checks, whole-output comparison and seeds.
- Keep the copyright and license notices in each official file you change. Replace a blank or comment-only line directly below them with a comment stating that Kirima UVM changed the file, with the year and a summary. Adding a line would shift the line numbers of later messages.
