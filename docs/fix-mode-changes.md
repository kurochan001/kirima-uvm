# What the fix mode changes

[日本語](fix-mode-changes.ja.md) · [README](../README.md) · [Getting started](getting-started.md) · [Evaluation of the fix build](fix-build.md) · [Patches](../patches/README.md)

The fix mode has 125 corrections toward IEEE 1800.2-2020. This page lists those
that an existing testbench is most likely to notice, and
[the macros of all of them](#all-macros). Without a macro none of them is
active.

![Corrections by part of a testbench: core classes 53, register model 43, sequences and sequencers 22, macros 7, TLM 6, pattern matching 2, predefined components 1.](diagrams/fix-areas.svg)

If a testbench behaves differently in the fix mode, look for the situation
below, and follow
[these steps](getting-started.md#5-if-the-fix-mode-shows-a-new-error) to confirm
the cause. The number in the last column leads to a page with the clause, the
tests and the limits.

We chose the rows by reading the impact that each patch states. We have not
measured how often they occur in real testbenches.

## New errors and warnings

A test that counts errors can fail because of these.

| Situation | Official release | Fix mode | Fix |
|---|---|---|---|
| `uvm_field_op::set` gets several operations without COPY | No report | `UVM_ERROR` | [0001](../checks/README.md) |
| The response queue of a sequence overflows | The response is dropped without a report | `UVM_ERROR`, unless the sequence calls `set_response_queue_error_report_enabled(0)` | [0060](../checks/response-report-default.md) |
| The response queue depth is set below the number of queued responses | No report | `UVM_ERROR`; the depth still changes | [0061](../checks/response-depth-check.md) |
| `create_object_by_name` or `create_component_by_name` gets an unknown name | Warning `BDTYP` | Error `BDTYP`; still returns null | [0037](../checks/factory-name.md) |
| The default sequence has a type that is not a sequence | Warning `PHASESEQ` | Error `PHASESEQ` | [0131](../checks/setting-reports.md) |
| `pack_field` or `pack_field_int` gets a size above its limit | Packs without a report | Reports an error and packs nothing | [0025](../checks/pack-size.md) |
| `enable_recording` or `disable_recording` is called during a transaction | Changes the stream without a report | Reports an error and keeps the stream | [0036](../checks/tr-state.md) |
| An empty `uvm_queue` is popped | No report from UVM | Warning `QUEUEPOP` | [0029](../checks/queue-empty.md) |
| A value of `uvm_reg_item` is set or read outside its range | No report; setting it grows the array | Warning `RegModel/INDEX`; no value changes | [0074](../checks/reg-item-index.md) |
| Code changes a quit count that `+UVM_MAX_QUIT_COUNT` fixed | Info | Warning; the change is still ignored | [0133](../checks/setting-reports.md) |

## Runs that no longer stop

The official release ends the simulation in most of these cases.

| Situation | Official release | Fix mode | Fix |
|---|---|---|---|
| `start_item` gets null or a sequence, or finds no sequencer | `UVM_FATAL` | `UVM_ERROR`, then returns | [0056](../checks/start-item-error.md) |
| The same with `finish_item` | Stops on a null handle, after `UVM_FATAL` without a sequencer | `UVM_ERROR`, then returns | [0057](../checks/finish-item-check.md) |
| A callback is deleted from an object that never had one | Stops on a null handle | Warning `CBUNREG` | [0021](../checks/cb-delete.md) |
| `uvm_push_sequencer` sends a second item | `UVM_FATAL` (`SQRSNDREQGNI`) | Goes on with the item | [0063](../checks/push-sqr-done.md) |
| A `uvm_sequence_library` starts without a sequencer | `UVM_FATAL` (`SEQLIB/VIRT_SEQ`) | Runs its sequences | [0130](../checks/seq-lib.md) |
| `set_frontdoor` of a register gets null | Stops on a null handle | Removes the frontdoor | [0114](../checks/frontdoor-clear.md) |
| `uvm_reg_mem_hdl_paths_seq` finds a path that it cannot access | Errors | One warning. Count the warnings if you relied on the errors | [0132](../checks/hdl-paths.md) |

## Order of calls

| Situation | Official release | Fix mode | Fix |
|---|---|---|---|
| A register and its fields both have `pre_write` or `pre_read` | Fields first | Register first | [0080](../checks/reg-hook-order.md) |
| A memory or a virtual field has post methods and callbacks | Method first, in `post_write` of a memory and `post_write` and `post_read` of a virtual field | Callbacks first | [0082](../checks/mem-post-write-order.md), [0087](../checks/vreg-field-post-order.md) |
| The run ends through `die` | `pre_abort` of `uvm_run_test_callback` first | `pre_abort` of the components first | [0003](../checks/abort.md) |
| `lock` is called while other requests wait | Granted at once | Waits for the current item and, with the default arbitration, for earlier items. `grab` is unchanged | [0116](../checks/lock-order.md) |
| A sequence is killed | Calls no post hook | Calls `post_body` and `post_start` if they have not begun | [0059](../checks/kill-post-hooks.md) |
| `phase_ready_to_end` spawns a thread | Killed at the end of the phase | Keeps running | [0055](../checks/phase-rte-threads.md) |
| A TLM FIFO is peeked | Writes nothing to `get_ap` | Writes to `get_ap` on every `peek`, so subscribers see the transaction more than once | [0042](../checks/fifo-peek.md) |
| A callback of an event is disabled | Called anyway | Not called | [0103](../checks/event-cb-mode.md) |

## Registers, memories and adapters

Check your adapter first. It sees most of these changes.

| Situation | Official release | Fix mode | Fix |
|---|---|---|---|
| Part of a register is written | Can enable extra bytes | Enables only the bytes of the field. [Illustration](verification-guide.md) | [0002](../checks/mask.md) |
| A field that shares no byte with another is accessed | Accesses the whole register if the bus word has other fields | Accesses the field alone, without the register hooks | [0093](../checks/field-byte-lanes.md) |
| An adapter gets data from a big-endian map | Bytes of the 64-bit word in reverse order | Value order. Remove a reversal from your adapter | [0008](../checks/endian.md) |
| A memory burst | The adapter gets `UVM_BURST_READ` or `UVM_BURST_WRITE` | It gets `UVM_READ` or `UVM_WRITE`. Use it with 0008 on a big-endian map | [0089](../checks/mem-bus-kind.md) |
| A register whose width is not a multiple of 8 | `n_bits` includes unused bits | Counts only used bits. An adapter that needs bytes must round up | [0090](../checks/bus-partial-bits.md) |
| A read-to-clear field is read through the backdoor | The mirror holds the value read | The mirror holds the value left in the design | [0085](../checks/backdoor-read-predict.md) |
| Coverage of a memory is sampled on a frontdoor access | One location too many | Once for each location accessed | [0083](../checks/mem-sample-count.md) |
| A memory region is requested after a release | Ignores the allocation mode and the locality | Follows them, so the random places change | [0092](../checks/mam-policy.md) |

## Printing and recording

These change logs and may affect scripts that read them.

| Situation | Official release | Fix mode | Fix |
|---|---|---|---|
| A component, or an item on a sequencer, is printed | The first line has the short name | It has the full name, unless you call `set_root_enabled(0)` | [0018](../checks/root-name.md) |
| A tree or a line printer is used | Prints no type and no size | Prints both | [0097](../checks/printer-columns.md) |
| A real field has the flag `UVM_REAL` or `UVM_REAL_EXP` | Printed with `%f` | Printed with `%g` or `%e` | [0044](../checks/real-radix.md) |
| A comparer has `set_show_max(0)` | No limit | No miscompare message | [0022](../checks/show-max.md) |
| A transaction is recorded | Records the final values only | Records the values at the start as well | [0053](../checks/tr-begin-record.md) |

## Settings and patterns

| Situation | Official release | Fix mode | Fix |
|---|---|---|---|
| `field_name` in `uvm_config_db` has `*`, `+` or `?` | `get` does not find it | A `get` of a matching name finds it | [0135](../checks/config-field.md) |
| A scope or a name has `^`, `$`, `\|`, `{`, `}` or `\` | Can have a special meaning | Matches only itself. Put a regular expression between slashes | [0134](../checks/glob-literal.md) |
| A scope has `+` and UVM runs without DPI | Matches only itself | Matches one or more characters, as with DPI | [0095](../checks/glob-plus.md) |
| Several resources match `uvm_resource_db::read_by_name` | Returns the lowest precedence | Returns the highest precedence | [0043](../checks/pool-precedence.md) |
| A component overrides `set_local` without `super` | Its field macros set nothing | Its field macros set the fields first | [0098](../checks/config-op.md) |

## Compilation

- `uvm_reg_mem_built_in_seq` is abstract, so code that constructs it no longer
  compiles. Derive a class from it. ([0005](../checks/virtual.md))
- `uvm_sequence_library`, `uvm_hdl_path_concat` and a few other classes have
  methods of the standard that the official release lacks.
  ([0009](../checks/seq-api.md), [0010](../checks/hdl-api.md),
  [0012](../checks/decls.md))

## All macros

Define `KIRIMA_UVM_FIX_ALL` for every fix, or single macros from the tables.
Some fixes change behavior together: use 0089 with 0008 on a big-endian map. We
ran the whole suite with all fixes, not with every combination.

**0001 to 0008: First eight tasks**

| Patch | Macro | Subject and checks |
|---|---|---|
| 0001 | `KIRIMA_UVM_FIX_FLAGS` | [the check for more than one operation flag](../checks/README.md) |
| 0002 | `KIRIMA_UVM_FIX_MASK` | [individual field writes](../checks/mask.md) |
| 0003 | `KIRIMA_UVM_FIX_ABORT` | [order of the abort callbacks](../checks/abort.md) |
| 0004 | `KIRIMA_UVM_FIX_FIFO` | [a register FIFO after `new`, its writes and its mirror check](../checks/fifo.md) |
| 0005 | `KIRIMA_UVM_FIX_VIRTUAL` | [the built-in register test sequence is a virtual class](../checks/virtual.md) |
| 0006 | `KIRIMA_UVM_FIX_EXCLUDE` | [block exclusion in the combined access sequence](../checks/exclude.md) |
| 0007 | `KIRIMA_UVM_FIX_MAP` | [address translation and the effective bus width](../checks/map.md) |
| 0008 | `KIRIMA_UVM_FIX_ENDIAN` | [big-endian data and the order of read data](../checks/endian.md) |

**0009 to 0017: Accessors and declarations**

| Patch | Macro | Subject and checks |
|---|---|---|
| 0009 | `KIRIMA_UVM_FIX_SEQ_API` | [the accessors of the sequence library](../checks/seq-api.md) |
| 0010 | `KIRIMA_UVM_FIX_HDL_API` | [the constructor and slice accessors of an HDL path](../checks/hdl-api.md) |
| 0011 | `KIRIMA_UVM_FIX_ACTIVE_POLICY` | [the active policies of an object](../checks/active-policy.md) |
| 0012 | `KIRIMA_UVM_FIX_DECLS` | [six declarations of the standard](../checks/decls.md) |
| 0013 | `KIRIMA_UVM_FIX_ABSTRACT` | [classes that are abstract where the standard says](../checks/abstract.md) |
| 0014 | `KIRIMA_UVM_FIX_UNPACK_ENUM` | [`uvm_unpack_enum` without its type](../checks/unpack-enum.md) |
| 0015 | `KIRIMA_UVM_FIX_SQR_IF_DEFAULT` | [the default item type of `uvm_sqr_if_base`](../checks/sqr-if-default.md) |
| 0016 | `KIRIMA_UVM_FIX_TYPE_ID` | [factory proxies of four abstract classes](../checks/type-id.md) |
| 0017 | `KIRIMA_UVM_FIX_PREDICTOR_NAME` | [predictors of unregistered bus types](../checks/predictor-name.md) |

**0018 to 0028: Printing, copying, comparing, packing, recording**

| Patch | Macro | Subject and checks |
|---|---|---|
| 0018 | `KIRIMA_UVM_FIX_ROOT_NAME` | [the full name of the first printed object](../checks/root-name.md) |
| 0019 | `KIRIMA_UVM_FIX_RADIX_ENABLED` | [printing values without radix strings](../checks/radix-enabled.md) |
| 0020 | `KIRIMA_UVM_FIX_COPIER_NAME` | [an unnamed copier by default](../checks/copier-name.md) |
| 0021 | `KIRIMA_UVM_FIX_CB_DELETE` | [deleting a callback from an object without callbacks](../checks/cb-delete.md) |
| 0022 | `KIRIMA_UVM_FIX_SHOW_MAX` | [a miscompare message limit of zero](../checks/show-max.md) |
| 0023 | `KIRIMA_UVM_FIX_MAX_DEPTH` | [printing below the maximum depth](../checks/max-depth.md) |
| 0024 | `KIRIMA_UVM_FIX_PACK_PAIR` | [UVM_PACK enables unpacking](../checks/pack-pair.md) |
| 0025 | `KIRIMA_UVM_FIX_PACK_SIZE` | [the size limits of pack_field and pack_field_int](../checks/pack-size.md) |
| 0026 | `KIRIMA_UVM_FIX_RECORD_INT` | [the recorder method of `uvm_record_int`](../checks/record-int.md) |
| 0027 | `KIRIMA_UVM_FIX_SHALLOW` | [the shallow recursion policy](../checks/shallow.md) |
| 0028 | `KIRIMA_UVM_FIX_LINK_FREED` | [links after freeing](../checks/link-freed.md) |

**0029 to 0055: Core classes**

| Patch | Macro | Subject and checks |
|---|---|---|
| 0029 | `KIRIMA_UVM_FIX_QUEUE_EMPTY` | [popping an empty uvm_queue](../checks/queue-empty.md) |
| 0030 | `KIRIMA_UVM_FIX_FIELD_OP` | [uvm_field_op before set and after flush](../checks/field-op.md) |
| 0031 | `KIRIMA_UVM_FIX_REPORT_RESET` | [resetting the settings of severity and id pairs](../checks/report-reset.md) |
| 0032 | `KIRIMA_UVM_FIX_OBJECTORS` | [the list of objectors after a drop](../checks/objectors.md) |
| 0033 | `KIRIMA_UVM_FIX_HEARTBEAT` | [restarting a heartbeat and the components it counts](../checks/heartbeat.md) |
| 0034 | `KIRIMA_UVM_FIX_TIME_NAME` | [the default name of uvm_time](../checks/time-name.md) |
| 0035 | `KIRIMA_UVM_FIX_REPORT_VERBOSITY` | [the default verbosity of the package report functions](../checks/report-verbosity.md) |
| 0036 | `KIRIMA_UVM_FIX_TR_STATE` | [the state of a transaction between accept or begin and end](../checks/tr-state.md) |
| 0037 | `KIRIMA_UVM_FIX_FACTORY_NAME` | [creating and looking up types by name](../checks/factory-name.md) |
| 0038 | `KIRIMA_UVM_FIX_STREAM_WARN` | [the warning for a stream that is not initialized](../checks/stream-warn.md) |
| 0039 | `KIRIMA_UVM_FIX_PORT_BASE` | [port type names, the relationship check and the default index](../checks/port-base.md) |
| 0040 | `KIRIMA_UVM_FIX_POOL_LOOKUP` | [the lookups of the resource pool](../checks/pool-lookup.md) |
| 0041 | `KIRIMA_UVM_FIX_FREE_STREAM` | [freeing a stream of a component](../checks/free-stream.md) |
| 0042 | `KIRIMA_UVM_FIX_FIFO_PEEK` | [the get analysis port of a fifo](../checks/fifo-peek.md) |
| 0043 | `KIRIMA_UVM_FIX_POOL_PRECEDENCE` | [the precedence of lookups by name](../checks/pool-precedence.md) |
| 0044 | `KIRIMA_UVM_FIX_REAL_RADIX` | [the radix of real fields](../checks/real-radix.md) |
| 0045 | `KIRIMA_UVM_FIX_DOMAINS_LIST` | [the list of domains](../checks/domains-list.md) |
| 0046 | `KIRIMA_UVM_FIX_CB_NEXT` | [the callback iterator after the last callback](../checks/cb-next.md) |
| 0047 | `KIRIMA_UVM_FIX_ABSTRACT_PARENT` | [an abstract component without a parent](../checks/abstract-parent.md) |
| 0048 | `KIRIMA_UVM_FIX_PHASE_READY_LIMIT` | [the default limit of ready_to_end iterations](../checks/phase-ready-limit.md) |
| 0049 | `KIRIMA_UVM_FIX_ROOT_GUARD` | [the error check of the root at the end of elaboration](../checks/root-guard.md) |
| 0050 | `KIRIMA_UVM_FIX_PHASE_FIND` | [find on the node of the phase looked up](../checks/phase-find.md) |
| 0051 | `KIRIMA_UVM_FIX_PHASE_WAIT` | [UVM_EQ and UVM_NE with UVM_PHASE_UNINITIALIZED](../checks/phase-wait.md) |
| 0052 | `KIRIMA_UVM_FIX_OBJECTION_TOTALS` | [totals of intermediate objects in propagation mode 0](../checks/objection-totals.md) |
| 0053 | `KIRIMA_UVM_FIX_TR_BEGIN_RECORD` | [recording the transaction when it begins](../checks/tr-begin-record.md) |
| 0054 | `KIRIMA_UVM_FIX_TLM2_PT_BW` | [the backward path through nested passthrough initiator sockets](../checks/tlm2-pt-bw.md) |
| 0055 | `KIRIMA_UVM_FIX_PHASE_RTE_THREADS` | [threads spawned in phase_ready_to_end](../checks/phase-rte-threads.md) |

**0056 to 0067: Sequences and sequencers**

| Patch | Macro | Subject and checks |
|---|---|---|
| 0056 | `KIRIMA_UVM_FIX_START_ITEM_ERROR` | [the severity of the argument checks of start_item](../checks/start-item-error.md) |
| 0057 | `KIRIMA_UVM_FIX_FINISH_ITEM_CHECK` | [the argument checks of finish_item](../checks/finish-item-check.md) |
| 0058 | `KIRIMA_UVM_FIX_FINISH_ITEM_CALLS` | [the sequence methods that finish_item calls](../checks/finish-item-calls.md) |
| 0059 | `KIRIMA_UVM_FIX_KILL_POST_HOOKS` | [the post hooks of a killed sequence](../checks/kill-post-hooks.md) |
| 0060 | `KIRIMA_UVM_FIX_RESPONSE_REPORT_DEFAULT` | [the default of the response queue error reports](../checks/response-report-default.md) |
| 0061 | `KIRIMA_UVM_FIX_RESPONSE_DEPTH_CHECK` | [a response queue depth below the queued responses](../checks/response-depth-check.md) |
| 0062 | `KIRIMA_UVM_FIX_STOP_SEQ_OBJECTION` | [the automatic phase objection of stopped sequences](../checks/stop-seq-objection.md) |
| 0063 | `KIRIMA_UVM_FIX_PUSH_SQR_DONE` | [the request FIFO of the push sequencer](../checks/push-sqr-done.md) |
| 0064 | `KIRIMA_UVM_FIX_ARB_USER_ONE` | [user arbitration with one available sequence](../checks/arb-user-one.md) |
| 0065 | `KIRIMA_UVM_FIX_SEQ_DEPTH` | [the calculated depth of a sequence item](../checks/seq-depth.md) |
| 0066 | `KIRIMA_UVM_FIX_ITEM_REPORT_FILTER` | [the reports of a sequence item that are not enabled](../checks/item-report-filter.md) |
| 0067 | `KIRIMA_UVM_FIX_TRY_NEXT_RESET` | [try_next_item after the selected sequence ends](../checks/try-next-reset.md) |

**0068 to 0093: Register model**

| Patch | Macro | Subject and checks |
|---|---|---|
| 0068 | `KIRIMA_UVM_FIX_MEM_LOCATION_OFFSET` | [the offset of a memory location](../checks/mem-location-offset.md) |
| 0069 | `KIRIMA_UVM_FIX_REG_FIELD_BY_NAME` | [finding a field of a register by name](../checks/reg-field-by-name.md) |
| 0070 | `KIRIMA_UVM_FIX_COVERAGE_PREVIOUS` | [the value that set_coverage returns](../checks/coverage-previous.md) |
| 0071 | `KIRIMA_UVM_FIX_RIGHTS_UNMAPPED` | [the access rights in a map without the memory](../checks/rights-unmapped.md) |
| 0072 | `KIRIMA_UVM_FIX_MEM_SEQ_NAMES` | [the default names of the single-memory sequences](../checks/mem-seq-names.md) |
| 0073 | `KIRIMA_UVM_FIX_MEM_WALK_EXCLUDE` | [the resources that exclude a block from the walk](../checks/mem-walk-exclude.md) |
| 0074 | `KIRIMA_UVM_FIX_REG_ITEM_INDEX` | [value indices outside the values of a register item](../checks/reg-item-index.md) |
| 0075 | `KIRIMA_UVM_FIX_TLM_BUS2REG_BYTES` | [the bytes that bus2reg of the TLM adapter converts](../checks/tlm-bus2reg-bytes.md) |
| 0076 | `KIRIMA_UVM_FIX_VREG_N_BYTES` | [the width of a virtual register in bytes](../checks/vreg-n-bytes.md) |
| 0077 | `KIRIMA_UVM_FIX_VREG_REGION` | [the memory region of a dynamic virtual register array](../checks/vreg-region.md) |
| 0078 | `KIRIMA_UVM_FIX_BLOCK_MAP_BY_NAME` | [finding a map of a sub-block by name](../checks/block-map-by-name.md) |
| 0079 | `KIRIMA_UVM_FIX_HDL_DEFAULT_INHERIT` | [the default abstraction of blocks and files](../checks/hdl-default-inherit.md) |
| 0080 | `KIRIMA_UVM_FIX_REG_HOOK_ORDER` | [register hooks before field hooks](../checks/reg-hook-order.md) |
| 0081 | `KIRIMA_UVM_FIX_HOOK_MAP` | [an address map that a pre hook changes](../checks/hook-map.md) |
| 0082 | `KIRIMA_UVM_FIX_MEM_POST_WRITE_ORDER` | [post_write of a memory after its callbacks](../checks/mem-post-write-order.md) |
| 0083 | `KIRIMA_UVM_FIX_MEM_SAMPLE_COUNT` | [one coverage sample for each memory location](../checks/mem-sample-count.md) |
| 0084 | `KIRIMA_UVM_FIX_BACKDOOR_INHERIT` | [an inherited backdoor that is not stored](../checks/backdoor-inherit.md) |
| 0085 | `KIRIMA_UVM_FIX_BACKDOOR_READ_PREDICT` | [the mirror after a backdoor read](../checks/backdoor-read-predict.md) |
| 0086 | `KIRIMA_UVM_FIX_BACKDOOR_CODEC` | [encode and decode of a user backdoor](../checks/backdoor-codec.md) |
| 0087 | `KIRIMA_UVM_FIX_VREG_FIELD_POST_ORDER` | [post methods of a virtual field](../checks/vreg-field-post-order.md) |
| 0088 | `KIRIMA_UVM_FIX_PREDICTOR_TARGET` | [the register that pre_predict selects](../checks/predictor-target.md) |
| 0089 | `KIRIMA_UVM_FIX_MEM_BUS_KIND` | [the kind of the bus operations of a burst](../checks/mem-bus-kind.md) |
| 0090 | `KIRIMA_UVM_FIX_BUS_PARTIAL_BITS` | [the bits that a bus operation transfers](../checks/bus-partial-bits.md) |
| 0091 | `KIRIMA_UVM_FIX_PREDICTOR_BYTE_ENABLES` | [byte enables of a wide register](../checks/predictor-byte-enables.md) |
| 0092 | `KIRIMA_UVM_FIX_MAM_POLICY` | [allocation mode and locality of memory regions](../checks/mam-policy.md) |
| 0093 | `KIRIMA_UVM_FIX_FIELD_BYTE_LANES` | [fields with their own bytes on the bus](../checks/field-byte-lanes.md) |

**0094 to 0117: Questions that needed a decision**

| Patch | Macro | Subject and checks |
|---|---|---|
| 0094 | `KIRIMA_UVM_FIX_EVENT_WAITERS` | [processes that wait on a reset event](../checks/event-waiters.md) |
| 0095 | `KIRIMA_UVM_FIX_GLOB_PLUS` | [the + of simplified patterns without DPI](../checks/glob-plus.md) |
| 0096 | `KIRIMA_UVM_FIX_FLUSH_SETTINGS` | [the settings that flush restores](../checks/flush-settings.md) |
| 0097 | `KIRIMA_UVM_FIX_PRINTER_COLUMNS` | [types and sizes in tree and line printers](../checks/printer-columns.md) |
| 0098 | `KIRIMA_UVM_FIX_CONFIG_OP` | [operations of the automatic configuration](../checks/config-op.md) |
| 0099 | `KIRIMA_UVM_FIX_COMPONENT_RENAME` | [a new name for a component](../checks/component-rename.md) |
| 0100 | `KIRIMA_UVM_FIX_CORE_SERVICE_BASE` | [core services with the methods of the standard](../checks/core-service-base.md) |
| 0101 | `KIRIMA_UVM_FIX_RECORD_COUNTS` | [the number of streams and recorders](../checks/record-counts.md) |
| 0102 | `KIRIMA_UVM_FIX_PRINTED_NAMES` | [two names that the standard prints](../checks/printed-names.md) |
| 0103 | `KIRIMA_UVM_FIX_EVENT_CB_MODE` | [disabled callbacks of events](../checks/event-cb-mode.md) |
| 0104 | `KIRIMA_UVM_FIX_MEM_MAP_ACCESS` | [the access of a memory in one address map](../checks/mem-map-access.md) |
| 0105 | `KIRIMA_UVM_FIX_REGION_END` | [the first offset after a memory region](../checks/region-end.md) |
| 0106 | `KIRIMA_UVM_FIX_PREDICTOR_STATUS` | [failed words of a wide register](../checks/predictor-status.md) |
| 0107 | `KIRIMA_UVM_FIX_RELEVANT_LIMIT` | [the limit on wait_for_relevant](../checks/relevant-limit.md) |
| 0108 | `KIRIMA_UVM_FIX_TEST_SEQ_SKIPS` | [what the register sequences skip](../checks/test-seq-skips.md) |
| 0109 | `KIRIMA_UVM_FIX_HDL_ANCESTORS` | [default design abstractions of ancestors](../checks/hdl-ancestors.md) |
| 0110 | `KIRIMA_UVM_FIX_PAYLOAD_SETTERS` | [the setters of an unpacked payload](../checks/payload-setters.md) |
| 0111 | `KIRIMA_UVM_FIX_NONE_VERBOSITY` | [reports that cannot be disabled](../checks/none-verbosity.md) |
| 0112 | `KIRIMA_UVM_FIX_ROOT_SEQUENCE` | [the root of a sequence without a parent](../checks/root-sequence.md) |
| 0113 | `KIRIMA_UVM_FIX_PACKER_CAPACITY` | [the number of bits in a packer](../checks/packer-capacity.md) |
| 0114 | `KIRIMA_UVM_FIX_FRONTDOOR_CLEAR` | [removing the frontdoor of a register](../checks/frontdoor-clear.md) |
| 0115 | `KIRIMA_UVM_FIX_PHASE_SCHEDULE_FIND` | [the schedule that find searches](../checks/phase-schedule-find.md) |
| 0116 | `KIRIMA_UVM_FIX_LOCK_ORDER` | [the order and time of granted locks](../checks/lock-order.md) |
| 0117 | `KIRIMA_UVM_FIX_EVENT_POOL_DEFAULTS` | [events in every event pool](../checks/event-pool-defaults.md) |

**0128 to 0135: Fixes confirmed on Verilator**

| Patch | Macro | Subject and checks |
|---|---|---|
| 0128 | `KIRIMA_UVM_FIX_SEQ_LIB_STATIC` | [statically registered sequences](../checks/seq-lib.md) |
| 0129 | `KIRIMA_UVM_FIX_SEQ_LIB_INDEX` | [the index variables of a sequence library](../checks/seq-lib.md) |
| 0130 | `KIRIMA_UVM_FIX_SEQ_LIB_NO_SEQUENCER` | [a sequence library without a sequencer](../checks/seq-lib.md) |
| 0131 | `KIRIMA_UVM_FIX_DEFAULT_SEQ_ERROR` | [a default sequence that is not a sequence](../checks/setting-reports.md) |
| 0132 | `KIRIMA_UVM_FIX_HDL_PATHS_WARNING` | [HDL paths that cannot be accessed](../checks/hdl-paths.md) |
| 0133 | `KIRIMA_UVM_FIX_QUIT_COUNT_WARNING` | [a change of a fixed quit count](../checks/setting-reports.md) |
| 0134 | `KIRIMA_UVM_FIX_GLOB_LITERAL` | [ordinary characters in patterns](../checks/glob-literal.md) |
| 0135 | `KIRIMA_UVM_FIX_CONFIG_FIELD` | [expressions as field names](../checks/config-field.md) |
