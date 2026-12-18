#======================================================================
# SQL-Ledger ERP
#
# © 2006-2023 DWS Systems Inc.                   https://sql-ledger.com
# © 2007-2026 Tekki (Rolf Stöckli)  https://github.com/Tekki/sql-ledger
#
#======================================================================
#
# AR / AP
#
#======================================================================


# any custom scripts for this one
for ('', "/$myconfig{dbname}", "/$form->{login}") {
  if (-f "$form->{path}/custom$_/aa.pl") {
    eval { require "$form->{path}/custom$_/aa.pl"; };
  }
}

use SL::VR;
use SL::RU;

1;
# end of main


# this is for our long dates
# $locale->text('January')
# $locale->text('February')
# $locale->text('March')
# $locale->text('April')
# $locale->text('May ')
# $locale->text('June')
# $locale->text('July')
# $locale->text('August')
# $locale->text('September')
# $locale->text('October')
# $locale->text('November')
# $locale->text('December')

# this is for our short month
# $locale->text('Jan')
# $locale->text('Feb')
# $locale->text('Mar')
# $locale->text('Apr')
# $locale->text('May')
# $locale->text('Jun')
# $locale->text('Jul')
# $locale->text('Aug')
# $locale->text('Sep')
# $locale->text('Oct')
# $locale->text('Nov')
# $locale->text('Dec')

# $locale->text('Add AR Transaction')
# $locale->text('Edit AR Transaction')
# $locale->text('Add AP Transaction')
# $locale->text('Edit AP Transaction')
# $locale->text('Add AP Voucher')
# $locale->text('Edit AP Voucher')

# $locale->text('Add Credit Note')
# $locale->text('Edit Credit Note')
# $locale->text('Add Debit Note')
# $locale->text('Edit Debit Note')


sub add {

  &create_links;

  %title = ( transaction => "$form->{ARAP} Transaction",
             credit_note => 'Credit Note',
             debit_note => 'Debit Note' );

  $arap = lc $form->{ARAP};

  if ($form->{batch}) {
    $title = "Add $form->{ARAP} Voucher";
    $form->{title} = $locale->text($title);
    $form->helpref(\%myconfig, \%slconfig, "${arap}_voucher");
    if ($form->{batchdescription}) {
      $form->{title} .= " / $form->{batchdescription}";
    }
  } else {
    $title = "Add $title{$form->{type}}";
    $form->{title} = $locale->text($title);
    $form->helpref(\%myconfig, \%slconfig, "${arap}_$form->{type}");
  }

  $form->{callback} = "$form->{script}?action=add&type=$form->{type}&path=$form->{path}&login=$form->{login}" unless $form->{callback};

  $form->{focus} ||= "amount_1";
  &display_form;

}


sub edit {

  &create_links;
  SL::RU->register(\%myconfig, $form);

  %title = ( transaction => "$form->{ARAP} Transaction",
             credit_note => 'Credit Note',
             debit_note => 'Debit Note' );

  if ($form->{batch}) {
    $title = "Edit $form->{ARAP} Voucher";
    $form->{title} = $locale->text($title);
    if ($form->{batchdescription}) {
      $form->{title} .= " / $form->{batchdescription}";
    }
  } else {
    $title = "Edit $title{$form->{type}}";
    $form->{title} = $locale->text($title);
  }

  $arap = lc $form->{ARAP};

  $form->helpref(\%myconfig, \%slconfig, "${arap}_$form->{type}");

  &display_form;

}


sub display_form {

  &form_header;
  &form_footer;

}


sub create_links {

  $readonly = $form->{readonly};
  $form->create_links($form->{ARAP}, \%myconfig, $form->{vc});
  $form->{readonly} ||= $readonly;

  for (qw(duedate taxincluded terms cashdiscount discountterms payment_accno payment_method language_code exchangerate)) { $temp{$_} = $form->{$_} }
  $temp{$form->{ARAP}} = $form->{$form->{ARAP}};

  if (exists $form->{oldinvtotal} && $form->{oldinvtotal} < 0) {
    $form->{type} = ($form->{vc} eq 'customer') ? 'credit_note' : 'debit_note';
    for (qw(invtotal totalpaid)) { $form->{"old$_"} *= -1 }
  }

  $form->{type} ||= "transaction";
  $form->{formname} ||= $form->{type};
  $form->{format} ||= $myconfig{outputformat};

  $form->{selectprinter} = "";
  for (@{ $form->{all_printer} }) { $form->{selectprinter} .= "$_->{printer}\n" }
  chomp $form->{selectprinter};

  if ($myconfig{printer}) {
    $form->{format} ||= "postscript";
  } else {
    $form->{format} ||= "pdf";
  }
  $form->{media} ||= $myconfig{printer};


# $locale->text('Transaction')
# $locale->text('Credit Note')
# $locale->text('Debit Note')

  %selectform = ( transaction => 'Transaction',
                  credit_note => 'Credit Note',
                  debit_note => 'Debit Note' );

  $form->{selectformname} = qq|$form->{type}--|.$locale->text($selectform{$form->{type}});

  if ($slconfig{latex}) {
    if (!$form->{batch}) {
      if ($form->{ARAP} eq 'AR') {
        if ($form->{type} eq 'credit_note') {
          $form->{selectformname} .= qq|\ncheck--|.$locale->text('Check');
        } else {
          $form->{selectformname} .= qq|\nreceipt--|.$locale->text('Receipt');
        }
      } else {
        if ($form->{type} eq 'debit_note') {
          $form->{selectformname} .= qq|\nreceipt--|.$locale->text('Receipt');
        } else {
          $form->{selectformname} .= qq|\ncheck--|.$locale->text('Check');
        }
      }
    }
  }

  if (!$form->{batch}) {
    if ($form->{ARAP} eq 'AR') {
      if ($form->{type} eq 'transaction') {
        $form->{selectformname} .= qq|\nremittance_voucher--|.$locale->text('Remittance Voucher') if $form->{remittancevoucher};
      }
    }
  }

  # currencies
  @curr = split /:/, $form->{currencies};
  $form->{defaultcurrency} = $curr[0];
  chomp $form->{defaultcurrency};

  for (@curr) { $form->{selectcurrency} .= "$_\n" }

  SL::AA->get_name(\%myconfig, $form);

  $form->{currency} =~ s/ //g;
  $form->{duedate} = $temp{duedate} if $temp{duedate};

  if ($form->{id}) {
    for (keys %temp) { $form->{$_} = $temp{$_} };
  }

  $form->{"old$form->{vc}"} = qq|$form->{$form->{vc}}--$form->{"$form->{vc}_id"}|;
  $form->{"old$form->{vc}number"} = $form->{"$form->{vc}number"};
  for (qw(transdate duedate currency)) { $form->{"old$_"} = $form->{$_} }

  # customers/vendors
  $form->{"select$form->{vc}"} = "";
  if (@{ $form->{"all_$form->{vc}"} }) {
    $form->{$form->{vc}} = qq|$form->{$form->{vc}}--$form->{"$form->{vc}_id"}|;
    for (@{ $form->{"all_$form->{vc}"} }) { $form->{"select$form->{vc}"} .= qq|$_->{name}--$_->{id}\n| }
  }

  # departments
  $form->{department} = "$form->{department}--$form->{department_id}" if $form->{department_id};
  &rebuild_departments;

  $form->{employee} = "$form->{employee}--$form->{employee_id}";
  # sales staff
  if (@{ $form->{all_employee} }) {
    $form->{selectemployee} = "\n";
    for (@{ $form->{all_employee} }) { $form->{selectemployee} .= qq|$_->{name}--$_->{id}\n| }
  }

  # projects
  if (@{ $form->{all_project} }) {
    $form->{selectprojectnumber} = "\n";
    for (@{ $form->{all_project} }) { $form->{selectprojectnumber} .= qq|$_->{projectnumber}--$_->{id}\n| }
  }

  if (@{ $form->{all_language} }) {
    $form->{selectlanguage} = "\n";
    for (@{ $form->{all_language} }) { $form->{selectlanguage} .= qq|$_->{code}--$_->{description}\n| }
  }

  $form->{roundchange} = "=$form->{roundchange}";

  # paymentmethod
  if (@{ $form->{all_paymentmethod} }) {
    $form->{selectpaymentmethod} = "\n";
    $form->{paymentmethod} = "$form->{paymentmethod}--$form->{paymentmethod_id}" if $form->{paymentmethod_id};
    for (@{ $form->{all_paymentmethod} }) {
      $form->{selectpaymentmethod} .= qq|$_->{description}--$_->{id}\n|;
      if ($_->{roundchange}) {
        $form->{roundchange} .= ";$_->{description}--$_->{id}=$_->{roundchange}"
      }
    }
  }

  # references
  &all_references;

  $form->{"select$form->{vc}"} = $form->escape($form->{"select$form->{vc}"},1);
  for (qw(formname currency department employee projectnumber language paymentmethod printer)) { $form->{"select$_"} = $form->escape($form->{"select$_"},1) }

  $form->{roundchange} = $form->escape($form->{roundchange},1);

  $netamount = 0;
  $tax = 0;
  $taxrate = 0;
  $ml = ($form->{ARAP} eq 'AR') ? 1 : -1;
  $ml *= -1 if $form->{type} =~ /_note/;

  foreach $key (keys %{ $form->{"$form->{ARAP}_links"} }) {

    $form->{"select$key"} = "";
    foreach $ref (@{ $form->{"$form->{ARAP}_links"}{$key} }) {
      if ($key eq "$form->{ARAP}_tax") {

        $desc_taxrate = $form->{"$ref->{accno}_rate"} * 100;

        $form->{"select$form->{ARAP}_tax_$ref->{accno}"}
          = $form->escape("$ref->{accno}--$ref->{description} $desc_taxrate%", 1);
        next;
      }
      $form->{"select$key"} .= "$ref->{accno}--$ref->{description}\n";
    }
    $form->{"select$key"} = $form->escape($form->{"select$key"},1);

    # if there is a value we have an old entry
    for $i (1 .. scalar @{ $form->{acc_trans}{$key} }) {

      if ($key eq "$form->{ARAP}_paid") {
        $form->{"$form->{ARAP}_paid_$i"} = "$form->{acc_trans}{$key}->[$i-1]->{accno}--$form->{acc_trans}{$key}->[$i-1]->{description}";
        $form->{"paid_$i"} = $form->{acc_trans}{$key}->[$i-1]->{amount} * -1 * $ml;
        $form->{"datepaid_$i"} = $form->{acc_trans}{$key}->[$i-1]->{transdate};
        $form->{"olddatepaid_$i"} = $form->{acc_trans}{$key}->[$i-1]->{transdate};
        $form->{"source_$i"} = $form->{acc_trans}{$key}->[$i-1]->{source};
        $form->{"memo_$i"} = $form->{acc_trans}{$key}->[$i-1]->{memo};

        $form->{"exchangerate_$i"} = $form->{acc_trans}{$key}->[$i-1]->{exchangerate};
        $form->{"cleared_$i"} = $form->{acc_trans}{$key}->[$i-1]->{cleared};
        $form->{"vr_id_$i"} = $form->{acc_trans}{$key}->[$i-1]->{vr_id};

        $form->{"paymentmethod_$i"} = "$form->{acc_trans}{$key}->[$i-1]->{paymentmethod}--$form->{acc_trans}{$key}->[$i-1]->{paymentmethod_id}";

        $form->{paidaccounts}++;

      } elsif ($key eq "$form->{ARAP}_discount") {

        $form->{"$form->{ARAP}_discount_paid"} = "$form->{acc_trans}{$key}->[$i-1]->{accno}--$form->{acc_trans}{$key}->[0]->{description}";
        $form->{"discount_paid"} = $form->{acc_trans}{$key}->[0]->{amount} * -1 * $ml;
        $form->{"discount_datepaid"} = $form->{acc_trans}{$key}->[0]->{transdate};
        $form->{"olddiscount_datepaid"} = $form->{acc_trans}{$key}->[0]->{transdate};
        $form->{"discount_source"} = $form->{acc_trans}{$key}->[0]->{source};
        $form->{"discount_memo"} = $form->{acc_trans}{$key}->[0]->{memo};

        $form->{"discount_exchangerate"} = $form->{acc_trans}{$key}->[0]->{exchangerate};
        $form->{"discount_cleared"} = $form->{acc_trans}{$key}->[0]->{cleared};
        $form->{"discount_paymentmethod"} = "$form->{acc_trans}{$key}->[0]->{paymentmethod_id}--$form->{acc_trans}{$key}->[0]->{paymentmethod}";

      } else {

        $akey = $key;
        $akey =~ s/$form->{ARAP}_//;

        if ($key eq "$form->{ARAP}_tax") {
          if (! $form->{acc_trans}{$key}->[$i-1]->{id}) {
            $form->{"${key}_$form->{acc_trans}{$key}->[$i-1]->{accno}"} = "$form->{acc_trans}{$key}->[$i-1]->{accno}--$form->{acc_trans}{$key}->[$i-1]->{description}";

            $amount = $form->{acc_trans}{$key}->[$i-1]->{amount} * $ml;
            $form->{"${akey}_$form->{acc_trans}{$key}->[$i-1]->{accno}"} += $amount;
          }

        } else {
          $form->{"${akey}_$i"} = $form->{acc_trans}{$key}->[$i-1]->{amount} * $ml;

          if ($akey eq 'amount') {
            $form->{"description_$i"} = $form->{acc_trans}{$key}->[$i-1]->{memo};
            $form->{rowcount}++;
            $netamount += $form->{"${akey}_$i"};

            $form->{"projectnumber_$i"} = "$form->{acc_trans}{$key}->[$i-1]->{projectnumber}--$form->{acc_trans}{$key}->[$i-1]->{project_id}" if $form->{acc_trans}{$key}->[$i-1]->{project_id};
          }
          $form->{"${key}_$i"} = "$form->{acc_trans}{$key}->[$i-1]->{accno}--$form->{acc_trans}{$key}->[$i-1]->{description}";
        }
      }
    }
  }

  if ($form->{paidaccounts}) {
    $i = $form->{paidaccounts} + 1;
  } else {
    $i = $form->{paidaccounts} = 1;
  }

  $form->{"$form->{ARAP}_paid_$i"} = $form->{payment_accno} if $form->{payment_accno};
  $form->{"paymentmethod_$i"} = $form->{payment_method} if $form->{payment_method};


  $tax = $form->{oldinvtotal} - $netamount;
  @taxaccounts = split / /, $form->{taxaccounts};

  if ($form->{taxincluded}) {
    $diff = 0;
    # add tax to individual amounts
    for $i (1 .. $form->{rowcount}) {
      if ($netamount) {
        $amount = $form->{"amount_$i"} * (1 + $tax / $netamount);
        $form->{"amount_$i"} = $form->round_amount($amount, $form->{precision});
      }
    }
  }

  if ($form->{type} =~ /_note/) {
    $form->{"select$form->{ARAP}_discount"} = "";
  }

  $form->{invtotal} = $netamount + $tax;


  if ($form->{id}) {

    $cdt = ($form->{cdt}) ? ($netamount - $form->{discount_paid}) : $netamount;

    for (@taxaccounts) {
      $tax = $form->round_amount($cdt * $form->{"${_}_rate"}, $form->{precision});
      if ($tax) {
        if ($form->{"tax_$_"} == $tax) {
          $form->{"calctax_$_"} = 1;
        }
      }
    }

    for (qw(printed emailed)) {
      for $formname (split / /, $form->{$_}) {
        $form->{"${formname}_$_"} = 1;
      }
    }

  } else {
    for (@taxaccounts) { $form->{"calctax_$_"} = 1 }
  }

  for (qw(payment discount)) { $form->{"${_}_accno"} = $form->escape($form->{"${_}_accno"},1) }
  $form->{payment_method} = $form->escape($form->{payment_method}, 1);

  $form->{"cd_available"} = $form->{invtotal} * $form->{cashdiscount};
  $form->{cashdiscount} *= 100;

  if ($form->{id} || !$form->{rowcount}) {
    $i = $form->{rowcount}++ || 1;
    $form->{"$form->{ARAP}_amount_$form->{rowcount}"} = $form->{"$form->{ARAP}_amount_$i"};
  }

  $form->{$form->{ARAP}} ||= $form->{"$form->{ARAP}_1"};
  $form->{rowcount} = 1 unless $form->{"$form->{ARAP}_amount_1"};

  $form->{locked} = ($form->{revtrans}) ? '1' : ($form->datetonum(\%myconfig, $form->{transdate}) <= $form->{closedto});

  # readonly
  if (! $form->{readonly}) {
    if ($form->{batch}) {
      $form->{readonly} = 1 if $myconfig{acs} =~ /Vouchers--Payable Batch/ || $form->{approved};
    } else {
      $form->{readonly} = 1 if $myconfig{acs} =~ /$form->{ARAP}--(Add Transaction| Note)/;
    }
  }

}


sub form_header {

  # format amounts
  $form->{exchangerate} = $form->format_amount(\%myconfig, $form->{exchangerate});

  if ($form->{defaultcurrency}) {
    $exchangerate = qq|<tr>|;
    $exchangerate .= qq|
                <th align=right nowrap>|.$locale->text('Currency').qq|</th>
                <td>
                  <table>
                    <tr>

                <td><select name=currency onChange="doSubmit(document.main)" accesskey="\$" title="[\$]">|
                .$form->select_option($form->{selectcurrency}, $form->{currency})
                .qq|</select></td>|;

    if ($form->{currency} ne $form->{defaultcurrency}) {
      $fdm = $form->dayofmonth($myconfig{dateformat}, $form->{transdate}, 'fdm');
      $ldm = $form->dayofmonth($myconfig{dateformat}, $form->{transdate});

      $exchangerate .= qq|
      <th align=right nowrap>|.$locale->text('Exchange Rate').qq| <span class="important">*</span></th>
      <td><input name=exchangerate class="inputright" size=10 value=$form->{exchangerate}>
          <a href=am.pl?action=list_exchangerates&transdatefrom=$fdm&transdateto=$ldm&currency=$form->{currency}&login=$form->{login}&path=$form->{path} target=_blank>&#9701;</a></td>|;
    }
    $exchangerate .= qq|</tr></table></td></tr>|;
  }

  if (($rows = $form->numtextrows($form->{notes}, 50) - 1) < 2) {
    $rows = 2;
  }
  $notes = qq|<textarea name=notes rows=$rows cols=50 wrap=soft accesskey="+" title="[+]">$form->{notes}</textarea>|;

  if (($rows = $form->numtextrows($form->{intnotes}, 50) - 1) < 2) {
    $rows = 2;
  }
  $intnotes = qq|<textarea name=intnotes rows=$rows cols=50 wrap=soft>$form->{intnotes}</textarea>|;

  $department = qq|
              <tr>
                <th align="right" nowrap>|.$locale->text('Department').qq|</th>
                <td><select name=department onChange="doSubmit(document.main)">|
                .$form->select_option($form->{selectdepartment}, $form->{department}, 1)
                .qq|
                </select>
                </td>
              </tr>
| if $form->{selectdepartment};


  $n = ($form->{creditremaining} < 0) ? "0" : "1";

  if ($form->{vc} eq 'customer') {
    $vclabel = $locale->text('Customer');
    $vcnumber = $locale->text('Customer Number');
    $lock = 'lock_sinumber';
  } else {
    $vclabel = $locale->text('Vendor');
    $vcnumber = $locale->text('Vendor Number');
  }

  if ($form->{id} && $form->{$lock}) {
    $invnumber = qq|
              <tr>
                <th align=right nowrap>|.$locale->text('Invoice Number').qq|</th>
                <td>|.$form->quote($form->{invnumber}).qq|</td>
              </tr>|.$form->hide_form("invnumber", "$lock");
  } else {
    $invnumber = qq|
              <tr>
                <th align=right nowrap>|.$locale->text('Invoice Number').qq|</th>
                <td><input name=invnumber size=20 value="|.$form->quote($form->{invnumber}).qq|" accesskey="," title="[,]"></td>
              </tr>|;

  }

  $vcref = qq|<a href="ct.pl?action=edit&db=$form->{vc}&id=$form->{"$form->{vc}_id"}&login=$form->{login}&path=$form->{path}" accesskey=":" title="$vclabel [:]" target="_blank">&#9701;</a>|;

  $vc = qq|<input type=hidden name=action value="Update">
              <tr>
                <th align=right nowrap>$vclabel <span class="important">*</span></th>
|;

  if ($form->{"select$form->{vc}"}) {
    $vc .= qq|
                <td><select name="$form->{vc}" onChange="doSubmit(document.main)" accesskey="/" title="[/]">|
      . $form->select_option($form->{"select$form->{vc}"}, $form->{$form->{vc}}, 1) . qq|</select>
                $vcref
                </td>
              </tr>
              <tr>
                <th align=right nowrap>$vcnumber</th>
                <td>$form->{"$form->{vc}number"}</td>
              </tr>
| . $form->hide_form("$form->{vc}number");
  } else {
    $vc .= qq|
                <td><input name="$form->{vc}" value="|
      . $form->quote($form->{$form->{vc}}) . qq|" size=35 accesskey="/" title="[/]">
                $vcref
                </td>
              </tr>
              <tr>
                <th align=right nowrap>$vcnumber</th>
                <td><input name="$form->{vc}number" value="$form->{"$form->{vc}number"}" size=35></td>
              </tr>
|;
  }

  $employee = $form->hide_form(qw(employee));

  if ($form->{selectemployee}) {
    $label = ($form->{ARAP} eq 'AR') ? $locale->text('Salesperson') : $locale->text('Employee');

    $employee = qq|
              <tr>
                <th align=right nowrap>$label</th>
                <td><select name=employee>|
                .$form->select_option($form->{selectemployee}, $form->{employee}, 1)
                .qq|
                </select>
                </td>
              </tr>
|;
  }

  for (qw(terms discountterms)) { $form->{$_} = "" if ! $form->{$_} }

  $focus = ($form->{focus}) ? $form->{focus} : "amount_$form->{rowcount}";

  if ($form->{"select$form->{ARAP}_discount"}) {
    $terms = qq|
               <tr>
                <th align="right" nowrap>|.$locale->text('Terms').qq|</th>
                <th align=left nowrap>
                <input name=cashdiscount class="inputright" size=3 value=|.$form->format_amount(\%myconfig, $form->{cashdiscount}).qq|> /
                <input name=discountterms class="inputright" size=3 value=$form->{discountterms}> |.$locale->text('Net').qq|
                <input name=terms class="inputright" size=3 value=$form->{terms}> |.$locale->text('days').qq|
                </th>
              </tr>
|;
  } else {
    $terms = qq|
               <tr>
                <th align="right" nowrap>|.$locale->text('Terms').qq|</th>
                <th align=left nowrap>
                |.$locale->text('Net').qq|
                <input name=terms class="inputright" size=3 value=$form->{terms}> |.$locale->text('days').qq|
                </th>
              </tr>
|;
  }

  $checked{onhold} = $form->{onhold} ? 'checked' : '';
  $onhold = qq|
              <tr>
                <td></td>
                <th nowrap align="left">
                  <input name="onhold" type="checkbox" class="checkbox" value="1" $checked{onhold} onChange="doSubmit(document.main)" accesskey="Z"> |.$locale->text('On Hold').qq|
                </th>
              </tr>|;

  if ($form->{batch} && ! $form->{approved}) {
    $transdate = qq|
                <td>$form->{transdate}</td>
                <input type=hidden name=transdate value=$form->{transdate}>
|;
  } else {
    $transdate = qq|
                <td nowrap><input name=transdate size=11 class=date value="$form->{transdate}" accesskey="*" title="$myconfig{dateformat} [*]">|
      . &js_calendar("main", "transdate")
      . qq|</td>|;
  }

  if ($form->{vc} eq 'vendor') {
    $dcn = qq|
              <tr>
                <th align=right nowrap>|.$locale->text('DCN').qq|</th>
                <td><input name=dcn size=60 value="|.$form->quote($form->{dcn}).qq|"></td>
              </tr>
|;
  } else {
    $dcn = qq|
              <tr valign=top>
                <th align=right nowrap>|.$locale->text('DCN').qq|</th>
                <td>$form->{dcn}</td>
              </tr>
| .$form->hide_form('dcn');
  }

  $reference_documents = &references;

  if (($rows = $form->numtextrows($form->{description}, 60, 5)) > 1) {
    $description = qq|<textarea name="description" rows=$rows cols=60 wrap=soft accesskey="-" title="[-]">$form->{description}</textarea>|;
  } else {
    $description = qq|<input name=description size=60 value="|.$form->quote($form->{description}).qq|" accesskey="-" title="[-]">|;
  }
  $description = qq|
              <tr valign=top>
                <th align=right nowrap>|.$locale->text('Description').qq|</th>
                <td>$description</td>
              </tr>
|;

  $title = $form->quote($form->{title});

  $form->{title} .= " / $form->{company}";

  $form->header;

  &calendar;

print qq|

<body onload="document.main.${focus}.focus()">

<form method="post" name="main" action="$form->{script}">

<input type=hidden name=title value="$title">
|;

  $form->info($form->{arap_message}) if $form->{arap_message};

  $form->hide_form(qw(id type printed emailed sort closedto locked oldtransdate oldduedate oldcurrency audittrail recurring checktax creditlimit creditremaining defaultcurrency rowcount oldterms batch batchid batchnumber batchdescription cdt precision remittancevoucher reference_rows referenceurl max_upload_size olddepartment company));
  $form->hide_form("select$form->{vc}");
  $form->hide_form(map { "select$_" } qw(formname currency department employee projectnumber language paymentmethod printer));
  $form->hide_form("old$form->{vc}", "$form->{vc}_id", "old$form->{vc}number");
  $form->hide_form(map { "select$_" } ("$form->{ARAP}_amount", "$form->{ARAP}", "$form->{ARAP}_paid", "$form->{ARAP}_discount"));

  $printed = $form->{printed};
  $printed =~ s/\s??$form->{formname}\s??//;
  for $formname (split / /, $printed) {
    $form->hide_form("${formname}_printed");
  }

  print qq|

<table width=100%>
  <tr class=listtop>
    <th class=listtop>$form->{title} $form->{helpref}</th>
  </tr>
  <tr height="5"></tr>
  <tr valign=top>
    <td>
      <table width=100%>
        <tr valign=top>
          <td>
            <table>
              $vc
              <tr>
                <th align=right nowrap>|.$locale->text('Address').qq|</th>
                <td>$form->{address1} $form->{streetname} $form->{buildingnumber} $form->{address2} $form->{city} $form->{state} $form->{zipcode} $form->{country}</td>
              </tr>
              <tr>
                <th align=right nowrap>|.$locale->text('Credit Limit').qq|</th>
                <td>
                  <table>
                    <tr>
                      <td>|.$form->format_amount(\%myconfig, $form->{creditlimit}, $form->{precision}, "0").qq|</td>
                      <td width=10></td>
                      <th align=right nowrap>|.$locale->text('Remaining').qq|</th>
                      <td class="plus$n">|.$form->format_amount(\%myconfig, $form->{creditremaining}, $form->{precision}, "0").qq|</td>
                    </tr>
                  </table>
                </td>
              </tr>
              $exchangerate
              <tr>
                <td>&nbsp;</td>
              </tr>
            </table>
          </td>
          <td align=right>
            <table>
              $department
              $employee
              $invnumber
              <tr>
                <th align=right nowrap>|.$locale->text('Order Number').qq|</th>
                <td><input name=ordnumber size=20 value="|.$form->quote($form->{ordnumber}).qq|"></td>
              </tr>
              <tr>
                <th align=right nowrap>|.$locale->text('Invoice Date').qq| <span class="important">*</span></th>
                $transdate
              </tr>
              <tr>
                <th align=right nowrap>|.$locale->text('Due Date').qq|</th>
                <td nowrap><input name=duedate size=11 class=date title="$myconfig{dateformat}" value="$form->{duedate}" />|.&js_calendar("main", "duedate").qq|</td>
              </tr>
              <tr>
                <th align=right nowrap>|.$locale->text('PO Number').qq|</th>
                <td><input name=ponumber size=20 value="|.$form->quote($form->{ponumber}).qq|"></td>
              </tr>
              $terms
              $onhold
            </table>
          </td>
        </tr>
        <tr>
          <td>
            <table>
              <tr>
                <td colspan=2>
                  $reference_documents
                </td>
              </tr>
              $dcn
              $description
            </table>
          </td>
        </tr>
      </table>
    </td>
  </tr>
  <tr>
    <td>
      <table>
|;

    if ($form->{selectprojectnumber}) {
      $project = qq|
          <th>|.$locale->text('Project').qq|</th>
|;
    }

     print qq|
        <tr>
          <th>|.$locale->text('Amount').qq|</th>
          <th></th>
          <th>|.$locale->text('Account').qq|</th>
          <th>|.$locale->text('Description').qq|</th>
          $project
        </tr>
|;

  $form->{subtotal} = 0;

  for $i (1 .. $form->{rowcount}) {

    if ($form->{selectprojectnumber}) {
      $project = qq|
          <td align=right><select name="projectnumber_$i">|
          .$form->select_option($form->{selectprojectnumber}, $form->{"projectnumber_$i"}, 1)
          .qq|</select></td>
|;
    }

    if (($rows = $form->numtextrows($form->{"description_$i"}, 40)) > 1) {
      $description = qq|<td><textarea name="description_$i" rows=$rows cols=40>$form->{"description_$i"}</textarea></td>|;
    } else {
      $description = qq|<td><input name="description_$i" size=40 value="|.$form->quote($form->{"description_$i"}).qq|"></td>|;
    }

    $form->{subtotal} += $form->{"amount_$i"};

    my $accesskey = $i == $form->{rowcount} ? 0 : $i;
    print qq|
        <tr valign=top>
          <td><input name="amount_$i" class="inputright" size=11 value="|
          .$form->format_amount(\%myconfig, $form->{"amount_$i"}, $form->{precision})
          .qq|" accesskey="$accesskey"></td>
          <td></td>
          <td><select name="$form->{ARAP}_amount_$i">|
          .$form->select_option($form->{"select$form->{ARAP}_amount"}, $form->{"$form->{ARAP}_amount_$i"})
          .qq|</select></td>
          $description
          $project
        </tr>
|;
  }

  foreach $item (split / /, $form->{taxaccounts}) {

    $form->{"calctax_$item"} = ($form->{"calctax_$item"}) ? "checked" : "";

    $form->{"tax_$item"} = $form->format_amount(\%myconfig, $form->{"tax_$item"}, $form->{precision}, 0);

    print qq|
        <tr>
          <td><input name="tax_$item" class="inputright" size=11 value=$form->{"tax_$item"}></td>
          <td align=right><input name="calctax_$item" class=checkbox type=checkbox value=1 $form->{"calctax_$item"}></td>
          <td><select name="$form->{ARAP}_tax_$item">|.$form->select_option($form->{"select$form->{ARAP}_tax_$item"}).qq|</select></td>
        </tr>
|;

    $form->hide_form(map { "${item}_$_" } qw(rate description taxnumber));
    $form->hide_form("select$form->{ARAP}_tax_$item");
  }


  if (!$form->{"$form->{ARAP}_discount_paid"}) {
    $form->{"$form->{ARAP}_discount_paid"} = $form->unescape($form->{discount_accno});
  }

  if ($form->{currency} eq $form->{defaultcurrency}) {
    @column_index = qw(datepaid source memo paid);
  } else {
    @column_index = qw(datepaid source memo paid exchangerate);
  }
  push @column_index, "paymentmethod" if $form->{selectpaymentmethod};
  push @column_index, "ARAP_paid";

  $column_data{datepaid} = "<th nowrap>".$locale->text('Date')."</th>";
  $column_data{paid} = "<th>".$locale->text('Amount')."</th>";
  $column_data{exchangerate} = "<th>".$locale->text('Exch')."</th>";
  $column_data{ARAP_paid} = "<th>".$locale->text('Account')."</th>";
  $column_data{source} = "<th>".$locale->text('Source')."</th>";
  $column_data{memo} = "<th>".$locale->text('Memo')."</th>";
  $column_data{paymentmethod} = "<th>".$locale->text('Method')."</th>";


  $total = "";
  $cashdiscount = "";
  $payments = "";

  $totalpaid = 0;

  if ($form->{cashdiscount}) {
    $discountavailable = qq|
  <tr>
    <td><span class="label">|.$locale->text('Cash Discount').qq|:</span> |.$form->format_amount(\%myconfig, $form->{cd_available}, $form->{precision}).qq|</td>
  </tr>
|;

    $cashdiscount = qq|
  <tr class=listheading>
    <th class=listheading>|.$locale->text('Cash Discount').qq|</th>
  </tr>

  <tr>
    <td>
      <table width=100%>
        <tr>
|;

    for (@column_index) { $cashdiscount .= qq|$column_data{$_}\n| }


    $totalpaid = $form->{"discount_paid"};

    $cashdiscount .= qq|
        </tr>
|;

    $exchangerate = qq|&nbsp;|;
    if ($form->{currency} ne $form->{defaultcurrency}) {
      $form->{discount_exchangerate} = $form->format_amount(\%myconfig, $form->{discount_exchangerate});
      $exchangerate = qq|<input name="discount_exchangerate" class="inputright" size=10 value=$form->{"discount_exchangerate"}>|.$form->hide_form(qw(olddiscount_datepaid));
    }

    $column_data{paid} = qq|<td align=center><input name="discount_paid" class="inputright" size=11 value=|.$form->format_amount(\%myconfig, $form->{"discount_paid"}, $form->{precision}).qq|></td>|;
    $column_data{ARAP_paid} = qq|<td align=center><select name="$form->{ARAP}_discount_paid">|.$form->select_option($form->{"select$form->{ARAP}_discount"}, $form->{"$form->{ARAP}_discount_paid"}).qq|</select></td>|;
    $column_data{datepaid} = qq|<td align=center nowrap><input name="discount_datepaid" size=11 class=date title="$myconfig{dateformat}" value="$form->{"discount_datepaid"}">|.&js_calendar("main", "discount_datepaid").qq|</td>|;
    $column_data{exchangerate} = qq|<td align=center>$exchangerate</td>|;
    $column_data{source} = qq|<td align=center><input name="discount_source" size=11 value="|.$form->quote($form->{"discount_source"}).qq|"></td>|;
    $column_data{memo} = qq|<td align=center><input name="discount_memo" size=11 value="|.$form->quote($form->{"discount_memo"}).qq|"></td>|;

    if ($form->{selectpaymentmethod}) {
      $column_data{paymentmethod} = qq|<td align=center><select name="discount_paymentmethod">|.$form->select_option($form->{"selectpaymentmethod"}, $form->{discount_paymentmethod}, 1).qq|</select></td>|;
    }

    $cashdiscount .= qq|
        <tr>
|;

    for (@column_index) { $cashdiscount .= qq|$column_data{$_}\n| }

    $cashdiscount .= qq|
        </tr>
|;

    $cashdiscount .= $form->hide_form(map { "discount_$_" } qw(cleared));

    $payments = qq|
  <tr class=listheading>
    <th class=listheading colspan=7>|.$locale->text('Payments').qq|</th>
  </tr>
|;

  } else {
    $payments = qq|
  <tr class=listheading>
    <th class=listheading>|.$locale->text('Payments').qq|</th>
  </tr>

  <tr>
    <td>
      <table width=100%>
        <tr>
|;

  for (@column_index) { $payments .= qq|$column_data{$_}\n| }

  $payments .= qq|
        </tr>
|;
  }

  if ($form->{batch}) {
    $cashdiscount = "";
    $payments = "";
    $form->{paidaccounts} = 0;
  }

  $cd_tax = 0;
  if ($form->{discount_paid} && $form->{cdt}) {
    $cdtp = $form->{discount_paid} / $form->{subtotal} if $form->{subtotal};
    for (split / /, $form->{taxaccounts}) {
      $cd_tax += $form->round_amount($form->{"tax_$_"} * $cdtp, $form->{precision});
    }
  }


  $form->{subtotal} = $form->format_amount(\%myconfig, $form->{subtotal} - $form->{discount_paid}, $form->{precision});
  $form->{invtotal} = $form->format_amount(\%myconfig, $form->{invtotal}, $form->{precision});

  $form->hide_form(qw(oldinvtotal oldtotalpaid taxaccounts));

  $taxincluded = "";
  $form->{taxincluded} = ($form->{taxincluded}) ? "checked" : "";

  if ($form->{taxaccounts}) {
    $taxincluded = qq|
              <tr>
                <td><input name=taxincluded class=checkbox type=checkbox value=1 $form->{taxincluded} onChange="doSubmit(document.main)"><span class="label"> |.$locale->text('Tax Included').qq|</span></td>
              </tr>
|;
  }

  print qq|
        <tr>
          <th align=right>$form->{invtotal}</th>
          <td></td>
          <td><select name="$form->{ARAP}">|
          .$form->select_option($form->{"select$form->{ARAP}"}, $form->{$form->{ARAP}})
          .qq|</select></td>
        </tr>
      </table>
    </td>
  </tr>
  <tr>
    <td>
      <table width=100%>
        $taxincluded
        <tr>
          <td width=50%><span class="label">|.$locale->text('Notes').qq|</span><br>
          $notes</td>
          <td width=50%><span class="label">|.$locale->text('Internal Notes').qq|</span><br>
          $intnotes</td>
        </tr>
      </table>
    </td>
  </tr>
  $discountavailable
  $cashdiscount
  $payments
|;

  $form->{paidaccounts}++ if ($form->{"paid_$form->{paidaccounts}"});
  $form->{"$form->{ARAP}_paid_$form->{paidaccounts}"} = $form->unescape($form->{payment_accno});
  $form->{"paymentmethod_$form->{paidaccounts}"} = $form->unescape($form->{payment_method});

  $roundto = 0;
  if ($form->{roundchange}) {
    %roundchange = split /[=;]/, $form->unescape($form->{roundchange});
    $roundto = $roundchange{''};
  }

  $totalpaid = 0;

  for $i (1 .. $form->{paidaccounts}) {

    print qq|
        <tr>
|;

    $form->{"exchangerate_$i"}
      = $form->{"exchangerate_$i"}
      ? $form->format_amount(\%myconfig, $form->{"exchangerate_$i"})
      : $form->{exchangerate};

    $exchangerate = qq|&nbsp;|;
    if ($form->{currency} ne $form->{defaultcurrency}) {
      $exchangerate = qq|<input name="exchangerate_$i" class="inputright" size=10 value=$form->{"exchangerate_$i"}>|.$form->hide_form("olddatepaid_$i");
    }

    $form->hide_form(map { "${_}_$i" } qw(vr_id cleared));

    $totalpaid += $form->{"paid_$i"};

    $column_data{paid} = qq|<td align=center><input name="paid_$i" class="inputright" size=11 value=|.$form->format_amount(\%myconfig, $form->{"paid_$i"}, $form->{precision}).qq|></td>|;
    $column_data{ARAP_paid} = qq|<td align=center><select name="$form->{ARAP}_paid_$i">|.$form->select_option($form->{"select$form->{ARAP}_paid"}, $form->{"$form->{ARAP}_paid_$i"}).qq|</select></td>|;
    $column_data{exchangerate} = qq|<td align=center>$exchangerate</td>|;
    if ($i == $form->{paidaccounts}) {
      $column_data{datepaid}
        = qq|<td align=center nowrap><input name="datepaid_$i" size=11 class=date value="$form->{"datepaid_$i"}" accesskey="." title="$myconfig{dateformat} [.]">|
        . &js_calendar("main", "datepaid_$i")
        . qq|</td>|;
    } else {
      my $errorclass
        = $form->{ARAP} eq 'AR'
        || $form->{"cleared_$i"}
        || $form->workingday(\%myconfig, $form->{"datepaid_$i"}) ? '' : ' error';
      $column_data{datepaid}
        = qq|<td align=center nowrap><input name="datepaid_$i" size=11 class="date$errorclass" title="$myconfig{dateformat}" value="$form->{"datepaid_$i"}">|
        . &js_calendar("main", "datepaid_$i")
        . qq|</td>|;
    }
    $column_data{source} = qq|<td align=center><input name="source_$i" size=11 value="|.$form->quote($form->{"source_$i"}).qq|"></td>|;
    $column_data{memo} = qq|<td align=center><input name="memo_$i" size=11 value="|.$form->quote($form->{"memo_$i"}).qq|"></td>|;

    if ($form->{selectpaymentmethod}) {
      if ($form->{"paymentmethod_$i"}) {
        if ($form->{"paid_$i"}) {
          $roundto = $roundchange{$form->{"paymentmethod_$i"}};
        }
      }

      $column_data{paymentmethod} = qq|<td align=center><select name="paymentmethod_$i">|.$form->select_option($form->{"selectpaymentmethod"}, $form->{"paymentmethod_$i"}, 1).qq|</select></td>|;
    }

    for (@column_index) { print qq|$column_data{$_}\n| }

    print "
        </tr>
";
  }

  $totalpaid = $form->round_amount($totalpaid, $form->{precision});

  if ($totalpaid == 0) {
    $roundto = $roundchange{$form->{"paymentmethod_$form->{paidaccounts}"}};
  }

  if ($roundto > 0.01) {
    $outstanding = $form->round_amount($form->{oldinvtotal} / $roundto, 0) * $roundto;
    $outstanding -= $totalpaid;
    $outstanding = $form->round_amount($outstanding / $roundto, 0) * $roundto;
  } else {
    $outstanding = $form->round_amount($form->{oldinvtotal} - $totalpaid, $form->{precision});
  }

  if ($outstanding) {
    # print total
    if ($outstanding > 0) {
      print qq|
          <tr>
            <td colspan=4><span class="label">|.$locale->text('Outstanding').":</span> ".$form->format_amount(\%myconfig, $outstanding, $form->{precision}).qq|</td>
          </tr>
|;
    } else {
      print qq|
          <tr>
            <td colspan=4><span class="label">|.$locale->text('Overpaid').":</span> ".$form->format_amount(\%myconfig, $outstanding * -1, $form->{precision}).qq|</td>
          </tr>
|;
    }
  }

  $form->hide_form(qw(address1 streetname buildingnumber address2 city state zipcode country paidaccounts payment_accno discount_accno payment_method roundchange cashovershort));

  print qq|
      </table>
    </td>
  </tr>
  <tr>
    <td><hr class="thick"></td>
  </tr>
</table>
|;

}


sub form_footer {

  $form->hide_form(qw(helpref callback path login _updated));

  $transdate = $form->datetonum(\%myconfig, $form->{transdate});

  if ($form->{readonly}) {

    &islocked;

  } else {

    &print_options;

    print "<br>";

    my @buttons = (
      {
        'Update'   => {ndx => 1, key => 'U', value => $locale->text('Update')},
        'Post'     => {ndx => 2, key => 'O', value => $locale->text('Post'), class => 'positive'},
        'Schedule' => {ndx => 3, key => 'H', value => $locale->text('Schedule')},
        'Post as new' =>
          {ndx => 4, key => 'N', value => $locale->text('Post as new'), class => 'positive'},
        'New Number' =>
          {ndx => 5, key => 'M', value => $locale->text('New Number'), class => 'critical'},
        'Delete' => {ndx => 6, key => 'D', value => $locale->text('Delete'), class => 'negative'},
      },
      {
        _label_                 => $locale->text('Share'),
        'Preview'               => {ndx => 10, key => 'V', value => $locale->text('Preview')},
        'Print'                 => {ndx => 11, key => 'P', value => $locale->text('Print')},
        'Print and Post'        => {ndx => 12, key => 'R', value => $locale->text('Print and Post')},
        'Print and Post as new' =>
          {ndx => 13, key => 'W', value => $locale->text('Print and Post as new')},
      },
    );

    delete $button{'Schedule'} if $form->{batch};

    if ($form->{id}) {

      if ($form->{locked} || $transdate <= $form->{closedto}) {
        for ('Post', 'Delete') { delete $buttons[0]{$_} }
        delete $buttons[1]{'Print and Post'};
      }

    } else {

      for ('Post as new', 'Delete') { delete $buttons[0]{$_} }
      delete $buttons[1]{'Print and Post as new'};

      if ($transdate <= $form->{closedto}) {
        delete $buttons[0]{'Print'};
        delete $buttons[1]{'Print and Post'};
      }
    }

    unless ($slconfig{latex}) {
      for ('Preview', 'Print and Post', 'Print and Post as new') { delete $buttons[1]{$_} }
    }

    if ($form->{onhold}) {
      delete $buttons[1];
      delete $buttons[0]{$_} for 'Post as new', 'Schedule';
    }

    $form->print_button_table(\@buttons);

  }

  if ($form->{menubar}) {
    require "$form->{path}/menu.pl";
    &menubar;
  }

  print q|
</form>|;
  &unload;
  print q|
</body>
</html>
|;

}


sub update {
  my $display = shift;

  $form->{_updated} = 1;

  if (!$display) {
    $form->{invtotal} = 0;

    $form->{exchangerate} = $form->parse_amount(\%myconfig, $form->{exchangerate});

    @flds = ("amount", "$form->{ARAP}_amount", "projectnumber", "description");
    $count = 0;
    @f = ();
    for $i (1 .. $form->{rowcount}) {
      $form->{"amount_$i"} = $form->parse_amount(\%myconfig, $form->{"amount_$i"});
      if ($form->{"amount_$i"}) {
        push @f, {};
        $j = $#f;

        for (@flds) { $f[$j]->{$_} = $form->{"${_}_$i"} }
        $count++;
      }
    }

    $form->redo_rows(\@flds, \@f, $count, $form->{rowcount});
    $form->{rowcount} = $count + 1;

    $form->{"$form->{ARAP}_amount_$form->{rowcount}"} = $form->{"$form->{ARAP}_amount_$count"};

    for (1 .. $form->{rowcount}) { $form->{invtotal} += $form->{"amount_$_"} }

    if ($form->{transdate} ne $form->{oldtransdate} || $form->{currency} ne $form->{oldcurrency}) {
      $form->{exchangerate} = $form->check_exchangerate(\%myconfig, $form->{currency}, $form->{transdate});
    }

    $form->{cashdiscount} = $form->parse_amount(\%myconfig, $form->{cashdiscount});
    $form->{discount_paid} = $form->parse_amount(\%myconfig, $form->{discount_paid});

    &rebuild_departments if $form->{department} ne $form->{olddepartment};

    if ($newname = &check_name($form->{vc})) {
      &rebuild_vc($form->{vc}, $form->{ARAP}, $form->{transdate});
    }

    if ($form->{oldterms} != $form->{terms}) {
      $form->{duedate} = $form->add_date(\%myconfig, $form->{transdate}, $form->{terms}, 'days');
      $newterms = 1;
      $form->{oldterms} = $form->{terms};
      $form->{oldduedate} = $form->{duedate};
    }

    if ($form->{duedate} ne $form->{oldduedate}) {
      $form->{terms} = $form->datediff(\%myconfig, $form->{transdate}, $form->{duedate});
      $newterms = 1;
      $form->{oldterms} = $form->{terms};
      $form->{oldduedate} = $form->{duedate};
    }

    if ($form->{transdate} ne $form->{oldtransdate}) {
      $form->{duedate} = $form->add_date(\%myconfig, $form->{transdate}, $form->{terms}, 'days') if ! $newterms;
      $form->{oldtransdate} = $form->{transdate};
      $newproj = &rebuild_vc($form->{vc}, $form->{ARAP}, $form->{transdate}) if ! $newname;
      if (! $newproj) {
        $form->all_projects(\%myconfig, undef, $form->{transdate});
        $form->{selectprojectnumber} = "";
        if (@{ $form->{all_project} }) {
          $form->{selectprojectnumber} = "\n";
          for (@{ $form->{all_project} }) { $form->{selectprojectnumber} .= qq|$_->{projectnumber}--$_->{id}\n| }
          $form->{selectprojectnumber} = $form->escape($form->{selectprojectnumber},1);
        }
      }

      if (@{ $form->{all_employee} }) {
        $form->{selectemployee} = "\n";
        for (@{ $form->{all_employee} }) { $form->{selectemployee} .= qq|$_->{name}--$_->{id}\n| }
        $form->{selectemployee} = $form->escape($form->{selectemployee},1);
      }
    }
  }

  # recalculate taxes
  @taxaccounts = split / /, $form->{taxaccounts};

  for (@taxaccounts) { $form->{"tax_$_"} = $form->parse_amount(\%myconfig, $form->{"tax_$_"}) }

  if ($form->{taxincluded}) {

    $ml = 1;

    for (0 .. 1) {
      $taxrate = 0;
      $diff = 0;

      for (@taxaccounts) {
        if (($form->{"${_}_rate"} * $ml) > 0) {
          if ($form->{"calctax_$_"}) {
            $taxrate += $form->{"${_}_rate"};
          } else {
            if ($form->{checktax}) {
              if ($form->{"tax_$_"}) {
                $taxrate += $form->{"${_}_rate"};
              }
            }
          }
        }
      }

      $taxrate *= $ml;

      foreach $item (@taxaccounts) {
        $desc_taxrate = $form->{"${item}_rate"} * 100;
        $form->{"select$form->{ARAP}_tax_$item"} = qq|$item--$form->{"${item}_description"} $desc_taxrate%|;
        $form->{"calctax_$item"} = 1 if $form->{calctax};

        if (($form->{"${item}_rate"} * $ml) > 0) {
          if ($taxrate) {
            $x = ($form->{cdt}) ? ($form->{invtotal} - $form->{discount_paid}) : $form->{invtotal};
            $x *= $form->{"${item}_rate"} / (1 + $taxrate);
            $y = $form->round_amount($x, $form->{precision});
            $tax = $form->round_amount($x - $diff, $form->{precision});
            $diff = $y - ($x - $diff);
          }
          $form->{"tax_$item"} = $tax if $form->{"calctax_$item"};

          $totaltax += $form->{"tax_$item"};
        }
      }
      $ml *= -1;
    }
    $totaltax += $form->round_amount($diff, $form->{precision});

    $form->{checktax} = 1;

  } else {
    foreach $item (@taxaccounts) {
      $form->{"calctax_$item"} = 1 if $form->{calctax};

      if ($form->{"calctax_$item"}) {
        $x = ($form->{cdt}) ? $form->{invtotal} - $form->{discount_paid} : $form->{invtotal};
        $form->{"tax_$item"} = $form->round_amount($x * $form->{"${item}_rate"}, $form->{precision});
      }
      $desc_taxrate = $form->{"${item}_rate"} * 100;

      $form->{"select$form->{ARAP}_tax_$item"} = qq|$item--$form->{"${item}_description"} $desc_taxrate%|;
      $totaltax += $form->{"tax_$item"};
    }
  }

  if ($form->{taxincluded}) {
    $netamount = $form->{invtotal} - $totaltax;
  } else {
    $netamount = $form->{invtotal};
    $form->{invtotal} += $totaltax;
  }

  # redo payment discount
  $form->{cd_available} = $form->{invtotal} * $form->{cashdiscount} / 100;

  if ($form->{discount_paid}) {
    if ($form->{discount_datepaid} ne $form->{olddiscount_datepaid} || $form->{currency} ne $form->{oldcurrency}) {
      if ($exchangerate = $form->check_exchangerate(\%myconfig, $form->{currency}, $form->{discount_datepaid})) {
        $form->{discount_exchangerate} = $exchangerate;
      }
    }
    $form->{olddiscount_datepaid} = $form->{discount_datepaid};
  }

  $form->{oldcurrency} = $form->{currency};

  $totalpaid = $form->{discount_paid};

  $j = 1;
  for $i (1 .. $form->{paidaccounts}) {
    if ($form->{"paid_$i"}) {
      for (qw(olddatepaid datepaid source memo cleared paymentmethod)) { $form->{"${_}_$j"} = $form->{"${_}_$i"} }
      for (qw(paid exchangerate)) { $form->{"${_}_$j"} = $form->parse_amount(\%myconfig, $form->{"${_}_$i"}) }

      $totalpaid += $form->{"paid_$j"};

      if ($form->{"datepaid_$j"} ne $form->{"olddatepaid_$j"} || $form->{currency} ne $form->{oldcurrency}) {
        if ($exchangerate = $form->check_exchangerate(\%myconfig, $form->{currency}, $form->{"datepaid_$j"})) {
          $form->{"exchangerate_$j"} = $exchangerate;
        }
      }

      $form->{"olddatepaid_$j"} = $form->{"datepaid_$j"};

      if ($j++ != $i) {
        for (qw(olddatepaid datepaid source memo paid exchangerate cleared)) { delete $form->{"${_}_$i"} }
      }
    } else {
      for (qw(olddatepaid datepaid source memo paid exchangerate cleared)) { delete $form->{"${_}_$i"} }
    }
  }

  $form->{payment_accno} = $form->escape($form->{"$form->{ARAP}_paid_$form->{paidaccounts}"},1);
  $form->{payment_method} = $form->escape($form->{"paymentmethod_$form->{paidaccounts}"},1);

  $form->{paidaccounts} = $j;

  $ml = ($form->{type} =~ /_note/) ? -1 : 1;
  $form->{creditremaining} -= ($form->{invtotal} - $totalpaid + $form->{oldtotalpaid} - $form->{oldinvtotal}) * $ml;
  $form->{oldinvtotal} = $form->{invtotal};
  $form->{oldtotalpaid} = $totalpaid;

  $form->{printed} =~ s/\s??$form->{formname}\s??//;
  $form->{printed} .= " $form->{formname}" if $form->{"$form->{formname}_printed"};
  $form->{printed} =~ s/^ //;

  &display_form;

}


sub post {

  $label = ($form->{vc} eq 'customer') ? $locale->text('Customer missing!') : $locale->text('Vendor missing!');

  # check if there is an invoice number, invoice and due date
  $form->isblank("transdate", $locale->text('Invoice Date missing!'));
  $form->isblank($form->{vc}, $label);

  $transdate = $form->datetonum(\%myconfig, $form->{transdate});

  $form->error($locale->text('Cannot post transaction for a closed period!')) if ($transdate <= $form->{closedto});

  $form->isblank("exchangerate", $locale->text('Exchange rate missing!')) if ($form->{currency} ne $form->{defaultcurrency});

  $roundto = 0;

  if ($form->{roundchange}) {
    %roundchange = split /[=;]/, $form->unescape($form->{roundchange});
    $roundto = $roundchange{''};
  }

  $paid = 0;
  for $i (1 .. $form->{paidaccounts}) {
    if ($form->{"paid_$i"}) {
      $paid += $form->parse_amount(\%myconfig, $form->{"paid_$i"});

      $datepaid = $form->datetonum(\%myconfig, $form->{"datepaid_$i"});

      $form->isblank("datepaid_$i", $locale->text('Payment date missing!'));

      $form->error($locale->text('Cannot post payment for a closed period!')) if ($datepaid <= $form->{closedto});

      if ($form->{currency} ne $form->{defaultcurrency}) {
        $form->{"exchangerate_$i"} = $form->{exchangerate} if ($transdate == $datepaid);
        $form->isblank("exchangerate_$i", $locale->text('Exchange rate for payment missing!'));
      }

      if ($form->{selectpaymentmethod}) {
        $roundto = $roundchange{$form->{"paymentmethod_$i"}};
      }
    }
  }

  $ARAP_paid = $form->{"$form->{ARAP}_paid_$form->{paidaccounts}"};
  $paymentmethod = $form->{"paymentmethod_$form->{paidaccounts}"};

  # if oldname ne name redo form
  ($name) = split /--/, $form->{$form->{vc}};
  if ($form->{"old$form->{vc}"} ne qq|$name--$form->{"$form->{vc}_id"}|) {
    &update;
    exit;
  }

  if (! $form->{repost}) {
    if ($form->{id} && ! $form->{batch}) {
      &repost;
      exit;
    }
  }

  # add discount to payments
  if ($form->{discount_paid}) {
    $form->{paidaccounts}++ if $form->{"paid_$form->{paidaccounts}"};
    $i = $form->{paidaccounts};

    for (qw(paid datepaid source memo exchangerate cleared)) { $form->{"${_}_$i"} = $form->{"discount_$_"} }
    $form->{discount_index} = $i;
    $form->{"$form->{ARAP}_paid_$i"} = $form->{"$form->{ARAP}_discount_paid"};
    $form->{"paymentmethod_$i"} = $form->{discount_paymentmethod};

    if ($form->{"paid_$i"}) {
      $paid += $form->parse_amount(\%myconfig, $form->{"paid_$i"});

      $datepaid = $form->datetonum(\%myconfig, $form->{"datepaid_$i"});
      $expired = $form->datetonum(\%myconfig, $form->add_date(\%myconfig, $form->{transdate}, $form->{discountterms}, 'days'));

      $form->isblank("datepaid_$i", $locale->text('Cash Discount date missing!'));

      $form->error($locale->text('Cannot post cash discount for a closed period!')) if ($datepaid <= $form->{closedto});

      $form->error($locale->text('Date for cash discount past due!')) if ($datepaid > $expired);

      $form->error($locale->text('Cash discount exceeds available discount!')) if $form->parse_amount(\%myconfig, $form->{"paid_$i"}) > ($form->{oldinvtotal} * $form->{cashdiscount});

      if ($form->{currency} ne $form->{defaultcurrency}) {
        $form->{"exchangerate_$i"} = $form->{exchangerate} if ($transdate == $datepaid);
        $form->isblank("exchangerate_$i", $locale->text('Exchange rate for cash discount missing!'));
      }
    }
  }

  if ($roundto > 0.01) {
    $total = $form->round_amount($form->{oldinvtotal} / $roundto, 0) * $roundto;
    $cashover = $form->round_amount($paid - $total - ($paid - $form->{oldinvtotal}), $form->{precision});

    if ($cashover) {
      if ($form->round_amount($paid, $form->{precision}) == $form->round_amount($total, $form->{precision})) {
        $i = ++$form->{paidaccounts};
        $form->{"paid_$i"} = $form->format_amount(\%myconfig, $cashover, $form->{precision});
        $form->{"datepaid_$i"} = $datepaid;
        $form->{"$form->{ARAP}_paid_$i"} = $form->{cashovershort};
      }
    }
  }

  $i = ++$form->{paidaccounts};
  $form->{"$form->{ARAP}_paid_$i"} = $ARAP_paid;
  $form->{"paymentmethod_$i"} = $paymentmethod;

  $form->{printed} =~ s/\s??$form->{formname}\s??//;
  if ($form->{"$form->{formname}_printed"}) {
    $form->{printed} .= " $form->{formname}";
  }
  $form->{printed} =~ s/^ //;

  $form->{userspath} = $slconfig{userspath};

  if ($form->{batch}) {
    $rc = SL::VR->post_transaction(\%myconfig, $form);
  } else {
    $rc = SL::AA->post_transaction(\%myconfig, $form);
    SL::RU->register(\%myconfig, $form);
  }

  if ($form->{callback}) {
    $form->{callback} =~ s/(batch|batchid|batchdescription)=.*?&//g;
    $form->{callback} .= "&batch=$form->{batch}&batchid=$form->{batchid}&transdate=$form->{transdate}&batchdescription=".$form->escape($form->{batchdescription},1);
  }

  if ($rc) {
    $form->redirect($locale->text('Transaction posted!'));
  } else {
    $form->error($locale->text('Cannot post transaction!'));
  }

}


sub delete {

  $form->{title} = $locale->text('Confirm!');

  $form->header;

  print qq|
<body>

<form method=post action=$form->{script}>
|;

  $form->{action} = "yes";
  $form->hide_form;

  print qq|
<h2 class=confirm>$form->{title}</h2>

<h4>|.$locale->text('Are you sure you want to delete Transaction').qq| $form->{invnumber}</h4>

<button name="action" class="critical submit" type="submit" value="yes" accesskey="J" title="|.$locale->text('Yes').qq| [J]">|.$locale->text('Yes').qq|</button>
<button name="action" class="submit" type="submit" value="cancel_continue" accesskey="K" title="|.$locale->text('Cancel').qq| [K]">|.$locale->text('Cancel').qq|</button>
</form>

</body>
</html>
|;

}



sub yes {

  if (SL::AA->delete_transaction(\%myconfig, $form)) {
    SL::RU->delete(\%myconfig, $form);
    $form->redirect($locale->text('Transaction deleted!'));
  } else {
    $form->error($locale->text('Cannot delete transaction!'));
  }

}


sub search {

  my (%d, %cb, %rb);
  $form->search_defaults(&_search_defaults, \%d, \%cb, \%rb);

  $form->create_links($form->{ARAP}, \%myconfig, $form->{vc});

  $form->{"select$form->{ARAP}"} = "\n";
  for (@{ $form->{"$form->{ARAP}_links"}{$form->{ARAP}} }) { $form->{"select$form->{ARAP}"} .= "$_->{accno}--$_->{description}\n" }

  if ($form->{vc} eq 'customer') {
    $vclabel     = $locale->text('Customer');
    $vcnumber    = $locale->text('Customer Number');
    $vctaxnumber = $locale->text('Taxnumber');
    $l_name      = qq|<input name="l_name" class=checkbox type=checkbox value=Y $cb{l_name}> $vclabel|;
    $l_customernumber
      = qq|<input name="l_customernumber" class=checkbox type=checkbox value=Y $cb{l_customernumber}> $vcnumber|;
    $l_till
      = qq|<input name="l_till" class=checkbox type=checkbox value=Y $cb{l_till}> | . $locale->text('Till');
  } else {
    $vclabel          = $locale->text('Vendor');
    $vcnumber         = $locale->text('Vendor Number');
    $vctaxnumber      = $locale->text('Taxnumber');
    $l_till           = '';
    $l_customernumber = '';
    $l_name = qq|<input name="l_name" class=checkbox type=checkbox value=Y $cb{l_name}> $vclabel|;
    $l_vendornumber
      = qq|<input name="l_vendornumber" class=checkbox type=checkbox value=Y $cb{l_vendornumber}> $vcnumber|;
  }

  if (@{ $form->{"all_$form->{vc}"} }) {
    $form->{"select$form->{vc}"} = "\n";
    for (@{ $form->{"all_$form->{vc}"} }) { $form->{"select$form->{vc}"} .= qq|$_->{name}--$_->{id}\n| }
    $vc = qq|
              <tr>
                <th align=right nowrap>$vclabel</th>
                <td colspan=3><select name="$form->{vc}" accesskey="/" title="[/]">|
                .$form->select_option($form->{"select$form->{vc}"}, undef, 1)
                .qq|</select>
                </td>
              </tr>
|;
  } else {
    $vc = qq|
              <tr>
                <th align=right nowrap>$vclabel</th>
                <td colspan=3><input name=$form->{vc} size=35 accesskey="/" title="[/]">
                </td>
              </tr>
              <tr>
                <th align=right nowrap>$vcnumber</th>
                <td colspan=3><input name="$form->{vc}number" size=35>
                </td>
              </tr>
|;
  }

  # departments
  if (@{ $form->{all_department} }) {
    $form->{selectdepartment} = "\n";

    for (@{ $form->{all_department} }) { $form->{selectdepartment} .= qq|$_->{description}--$_->{id}\n| }

    $l_department = qq|<input name="l_department" class=checkbox type=checkbox value=Y $cb{l_department}> |.$locale->text('Department');

    $department = qq|
        <tr>
          <th align=right nowrap>|.$locale->text('Department').qq|</th>
          <td><select name=department>|
          .$form->select_option($form->{selectdepartment}, undef, 1)
          .qq|</select></td>
        </tr>
|;
  }

  if (@{ $form->{all_warehouse} }) {
    $form->{selectwarehouse} = "\n";
    $form->{warehouse} = qq|$form->{warehouse}--$form->{warehouse_id}|;

    for (@{ $form->{all_warehouse} }) { $form->{selectwarehouse} .= qq|$_->{description}--$_->{id}\n| }

    $warehouse = qq|
            <tr>
              <th align=right>|.$locale->text('Warehouse').qq|</th>
              <td><select name=warehouse>|
              .$form->select_option($form->{selectwarehouse}, undef, 1)
              .qq|</select>
              </td>
              <input type=hidden name=selectwarehouse value="|
              .$form->escape($form->{selectwarehouse},1).qq|">
            </tr>
|;

    $l_warehouse = qq|<input name="l_warehouse" class=checkbox type=checkbox value=Y $cb{l_warehouse}> |.$locale->text('Warehouse');

  }


  if (@{ $form->{all_employee} }) {
    $form->{selectemployee} = "\n";
    for (@{ $form->{all_employee} }) { $form->{selectemployee} .= qq|$_->{name}--$_->{id}\n| }

    $employeelabel = ($form->{ARAP} eq 'AR') ? $locale->text('Salesperson') : $locale->text('Employee');

    $employee = qq|
        <tr>
          <th align=right nowrap>$employeelabel</th>
          <td><select name=employee>|
          .$form->select_option($form->{selectemployee}, undef, 1)
          .qq|</select></td>
        </tr>
|;

    $l_employee = qq|<input name="l_employee" class=checkbox type=checkbox value=Y $cb{l_employee}> $employeelabel|;

  }

  if (@{ $form->{all_project} }) {
    $form->{selectprojectnumber}
      = "\n"
      . $locale->text('(none)') . '--'
      . SL::AA->NO_PROJECTS . "\n"
      . $locale->text('(empty)') . '--'
      . SL::AA->EMPTY_PROJECTS . "\n";

    for (@{ $form->{all_project} }) { $form->{selectprojectnumber} .= qq|$_->{projectnumber}--$_->{id}\n| }

    $project = qq|
            <tr>
              <th align=right>|.$locale->text('Project').qq|</th>
              <td><select name=projectnumber>|
              .$form->select_option($form->{selectprojectnumber}, undef, 1)
              .qq|</select>
              </td>
              <input type=hidden name=selectprojectnumber value="|
              .$form->escape($form->{selectprojectnumber},1).qq|">
            </tr>
|;

    $l_projectnumber = qq|<input name="l_projectnumber" class=checkbox type=checkbox value=Y $cb{l_projectnumber}> |.$locale->text('Project');

  }

  if ($form->{ARAP} eq 'AR') {
    $form->{title} = $locale->text('AR Transactions');
    $form->helpref(\%myconfig, \%slconfig, "ar_transactions");
  } else {
    $form->{title} = $locale->text('AP Transactions');
    $form->helpref(\%myconfig, \%slconfig, "ap_transactions");
  }

  $invnumber = qq|
        <tr>
          <th align=right nowrap>|.$locale->text('Invoice Number').qq|</th>
          <td><input name=invnumber size=20></td>
        </tr>
        <tr>
          <th align=right nowrap>|.$locale->text('Description').qq|</th>
          <td><input name=description size=40 accesskey="-" title="[-]"></td>
        </tr>
        <tr>
          <th align=right nowrap>|.$locale->text('Order Number').qq|</th>
          <td><input name=ordnumber size=20></td>
        </tr>
        <tr>
          <th align=right nowrap>|.$locale->text('PO Number').qq|</th>
          <td><input name=ponumber size=20></td>
        </tr>
        <tr>
          <th align=right nowrap>|.$locale->text('Source').qq|</th>
          <td><input name=source size=40></td>
        </tr>
        <tr>
          <th align=right nowrap>|.$locale->text('Line Item').qq|</th>
          <td><input name=memo size=40></td>
        </tr>
        <tr>
          <th align=right nowrap>|.$locale->text('Notes').qq|</th>
          <td><input name=notes size=40 accesskey="+" title="[+]"></td>
        </tr>
|;

  $openclosed = qq|
              <tr>
                <td nowrap><input name=open class=checkbox type=checkbox value=Y $cb{open}> |.$locale->text('Open').qq|</td>
                <td nowrap><input name=closed class=checkbox type=checkbox value=Y $cb{closed}> |.$locale->text('Closed').qq|</td>
                <td nowrap><input name=onhold class=checkbox type=checkbox value=Y $cb{onhold}> |.$locale->text('On Hold').qq|</td>
                <td nowrap><input name=notonhold class=checkbox type=checkbox value=Y $cb{notonhold}> |.$locale->text('Not on Hold').qq|</td>
              </tr>
              <tr>
                <td nowrap><input name=paidlate class=checkbox type=checkbox value=Y $cb{paidlate}> |.$locale->text('Paid Late').qq|</td>
                <td nowrap><input name=paidearly class=checkbox type=checkbox value=Y $cb{paidearly}> |.$locale->text('Paid Early').qq|</td>
              </tr>
|;

  $summary = qq|
              <tr>
                <td><input name="detail" type="radio" class="radio" value="" $rb{detail}{summary}> |.$locale->text('Summary').qq|</td>
                <td><input name="detail" type="radio" class="radio" value="detail" $rb{detail}{detail}> |.$locale->text('Detail').qq|</td>
                <td><input name="detail" type="radio" class="radio" value="payment" $rb{detail}{payment}> |.$locale->text('Payments').qq|</td>
              </tr>
|;


  if ($form->{outstanding}) {
    if ($form->{ARAP} eq 'AR') {
      $form->{title} = $locale->text('AR Outstanding');
      $form->helpref(\%myconfig, \%slconfig, "ar_outstanding");
    } else {
      $form->{title} = $locale->text('AP Outstanding');
      $form->helpref(\%myconfig, \%slconfig, "ap_outstanding");
    }

    $invnumber = "";
    $openclosed = "";
    $summary = "";

  }

  if (@{ $form->{all_years} }) {
    # accounting years
    $selectaccountingyear = "\n";
    for (@{ $form->{all_years} }) { $selectaccountingyear .= qq|$_\n| }
    $selectaccountingmonth = "\n";
    for (sort keys %{ $form->{all_month} }) { $selectaccountingmonth .= qq|$_--|.$locale->text($form->{all_month}{$_}).qq|\n| }

    $selectfrom = qq|
      <tr>
        <th align=right>|.$locale->text('Period').qq|</th>
        <td>
        <select name=month>|.$form->select_option($selectaccountingmonth, undef, 1, 1).qq|</select>
        <select name=year>|.$form->select_option($selectaccountingyear, undef, 1).qq|</select>
        <input name=interval class=radio type=radio value=0 $rb{interval}{current}>&nbsp;|.$locale->text('Current').qq|
        <input name=interval class=radio type=radio value=1 $rb{interval}{month}>&nbsp;|.$locale->text('Month').qq|
        <input name=interval class=radio type=radio value=3 $rb{interval}{quarter}>&nbsp;|.$locale->text('Quarter').qq|
        <input name=interval class=radio type=radio value=12 $rb{interval}{year}>&nbsp;|.$locale->text('Year').qq|
        </td>
      </tr>
|;
  }


  @f = ();
  push @f, qq|<input name="l_runningnumber" class=checkbox type=checkbox value=Y $cb{l_runningnumber}> |.$locale->text('No.');
  push @f, qq|<input name="l_id" class=checkbox type=checkbox value=Y $cb{l_id}> |.$locale->text('ID');
  push @f, qq|<input name="l_invnumber" class=checkbox type=checkbox value=Y $cb{l_invnumber}> |.$locale->text('Invoice Number');
  push @f, qq|<input name="l_ordnumber" class=checkbox type=checkbox value=Y $cb{l_ordnumber}> |.$locale->text('Order Number');
  push @f, qq|<input name="l_description" class=checkbox type=checkbox value=Y $cb{l_description}> |.$locale->text('Description');
  push @f, qq|<input name="l_ponumber" class=checkbox type=checkbox value=Y $cb{l_ponumber}> |.$locale->text('PO Number');
  push @f, qq|<input name="l_transdate" class=checkbox type=checkbox value=Y $cb{l_transdate}> |.$locale->text('Invoice Date');
  push @f, qq|<input name="l_onhold" class=checkbox type=checkbox value=Y $cb{l_onhold}> |.$locale->text('On Hold');
  push @f, '';
  push @f, $l_name;
  push @f, $l_customernumber if $l_customernumber;
  push @f, $l_vendornumber if $l_vendornumber;
  push @f, qq|<input name="l_taxnumber" class=checkbox type=checkbox value=Y $cb{l_taxnumber}> $vctaxnumber|;
  push @f, qq|<input name="l_address" class=checkbox type=checkbox value=Y $cb{l_address}> |.$locale->text('Address');
  push @f, qq|<input name="l_contact" class=checkbox type=checkbox value=Y $cb{l_contact}> |.$locale->text('Contact');
  push @f, qq|<input name="l_vcnotes" class=checkbox type=checkbox value=Y $cb{l_vcnotes}> |.$locale->text('Notes');
  push @f, $l_employee if $l_employee;
  push @f, $l_department if $l_department;
  push @f, $l_projectnumber if $l_projectnumber;
  push @f, '';
  push @f, qq|<input name="l_netamount" class=checkbox type=checkbox value=Y $cb{l_netamount}> |.$locale->text('Amount');
  push @f, qq|<input name="l_tax" class=checkbox type=checkbox value=Y $cb{l_tax}> |.$locale->text('Tax');
  push @f, qq|<input name="l_amount" class=checkbox type=checkbox value=Y $cb{l_amount}> |.$locale->text('Total');
  push @f, qq|<input name="l_curr" class=checkbox type=checkbox value=Y $cb{l_curr}> |.$locale->text('Currency');
  push @f, qq|<input name="l_datepaid" class=checkbox type=checkbox value=Y $cb{l_datepaid}> |.$locale->text('Date Paid');
  push @f, qq|<input name="l_paymentdiff" class=checkbox type=checkbox value=Y $cb{l_paymentdiff}> |.$locale->text('Payment Difference');
  push @f, qq|<input name="l_paid" class=checkbox type=checkbox value=Y $cb{l_paid}> |.$locale->text('Paid');
  push @f, qq|<input name="l_paymentaccount" class=checkbox type=checkbox value=Y $cb{l_paymentaccount}> |.$locale->text('Payment Account');
  push @f, qq|<input name="l_paymentmethod" class=checkbox type=checkbox value=Y $cb{l_paymentmethod}> |.$locale->text('Payment Method');
  push @f, qq|<input name="l_duedate" class=checkbox type=checkbox value=Y $cb{l_duedate}> |.$locale->text('Due Date');
  push @f, qq|<input name="l_due" class=checkbox type=checkbox value=Y $cb{l_due}> |.$locale->text('Due');
  push @f, qq|<input name="l_dcn" class=checkbox type=checkbox value=Y $cb{l_dcn}> |.$locale->text('DCN');
  push @f, '';
  push @f, qq|<input name="l_memo" class=checkbox type=checkbox value=Y $cb{l_memo}> |.$locale->text('Line Item');
  push @f, qq|<input name="l_notes" class=checkbox type=checkbox value=Y $cb{l_notes}> |.$locale->text('Notes');
  push @f, $l_till if $l_till;
  push @f, $l_warehouse if $l_warehouse;
  push @f, qq|<input name="l_shippingpoint" class=checkbox type=checkbox value=Y $cb{l_shippingpoint}> |.$locale->text('Shipping Point');
  push @f, qq|<input name="l_shipvia" class=checkbox type=checkbox value=Y $cb{l_shipvia}> |.$locale->text('Ship via');
  push @f, qq|<input name="l_waybill" class=checkbox type=checkbox value=Y $cb{l_waybill}> |.$locale->text('Waybill');


  $form->header;

  &calendar;

  my $focus = $form->{focus} || $d{focus} || ($form->{outstanding} ? $form->{vc} : 'invnumber');

  print qq|
<body onload="document.main.$focus.focus()">

<form method=post name="main" action="$form->{script}">

<table width=100%>
  <tr><th class=listtop>$form->{title} $form->{helpref}</th></tr>
  <tr height="5"></tr>
  <tr>
    <td>
      <table>
        <tr valign=top>
          <td>
            <table>
              <tr>
                <th align=right>|.$locale->text('Account').qq|</th>
                <td colspan=3><select name=$form->{ARAP}>|
                .$form->select_option($form->{"select$form->{ARAP}"})
                .qq|</select></td>
              </tr>
              $vc
              $invnumber
              <tr>
                <th align=right nowrap>|.$locale->text('From').qq|</th>
                <td colspan=3 nowrap><input name=transdatefrom size=11 class=date accesskey="*" title="$myconfig{dateformat} [*]"> <span class="label">|.&js_calendar("main", "transdatefrom").$locale->text('To').qq|</span> <input name=transdateto size=11 class=date title="$myconfig{dateformat}">|.&js_calendar("main", "transdateto").qq|</td>
              </tr>
              $selectfrom
            </table>
          </td>

          <td>
            <table>
              $employee
              $department
              $project
              $warehouse
              <tr>
                <th align=right>|.$locale->text('Shipping Point').qq|</th>
                <td colspan=3><input name=shippingpoint size=40></td>
              </tr>
              <tr>
                <th align=right>|.$locale->text('Ship via').qq|</th>
                <td colspan=3><input name=shipvia size=40></td>
              </tr>
              <tr>
                <th align=right>|.$locale->text('Waybill').qq|</th>
                <td colspan=3><input name=waybill size=40></td>
              </tr>
            </table>
          </td>
        </tr>
      </table>
    </td>
  </tr>
  <tr>
    <td>
      <table>
        <tr>
          <th align=right nowrap>|.$locale->text('Include in Report').qq|</th>
          <td>
            <table width=100%>
              $openclosed
              $summary
|;

  $form->{title} = $title;

  $form->hide_form(qw(title outstanding helpref));

  while (@f) {
    print qq|<tr>\n|;
    for (1 .. 5) {
      my $fld = shift @f or last;
      print qq|<td nowrap>$fld</td>\n|
    }
    print qq|</tr>\n|;
  }

  print qq|
              <tr>
                <td nowrap><input name="l_subtotal" class=checkbox type=checkbox value=Y $cb{l_subtotal}> |.$locale->text('Subtotal').qq|</td>
              </tr>
            </table>
          </td>
        </tr>
      </table>
    </td>
  </tr>
  <tr>
    <td><hr class="thick"></td>
  </tr>
</table>

<br>
<input type=hidden name=action value=continue>
<button class="submit" type="submit" name="action" value="continue" accesskey="C" title="|.$locale->text('Continue').qq| [C]">|.$locale->text('Continue').qq|</button>|;

  $form->hide_form(qw(nextsub path login));

  print qq|
</form>
|;

  if ($form->{menubar}) {
    require "$form->{path}/menu.pl";
    &menubar;
  }

  print qq|

</body>
</html>
|;

}

sub transactions {

  my %d;
  $form->report_defaults(&_transactions_defaults, \%d);

  if ($form->{$form->{vc}}) {
    ($form->{$form->{vc}}, $form->{"$form->{vc}_id"}) = split(/--/, $form->{$form->{vc}});
  }

  SL::AA->transactions(\%myconfig, $form);

  $href = "$form->{script}?action=transactions";
  for (qw(direction oldsort till outstanding path login revtrans)) { $href .= qq|&$_=$form->{$_}| }
  $href .= "&title=".$form->escape($form->{title});
  $href .= "&helpref=".$form->escape($form->{helpref});

  $form->sort_order();

  $callback = "$form->{script}?action=transactions";
  for (qw(direction oldsort till outstanding path login)) { $callback .= qq|&$_=$form->{$_}| }
  $callback .= "&title=".$form->escape($form->{title},1);
  $callback .= "&helpref=".$form->escape($form->{helpref},1);

  if ($form->{$form->{ARAP}}) {
    $callback .= "&$form->{ARAP}=".$form->escape($form->{$form->{ARAP}},1);
    $href .= "&$form->{ARAP}=".$form->escape($form->{$form->{ARAP}});
    $form->{$form->{ARAP}} =~ s/--/ /;
    $option = $locale->text('Account')." : $form->{$form->{ARAP}}";
  }

  if ($form->{$form->{vc}}) {
    $callback .= "&$form->{vc}=".$form->escape($form->{$form->{vc}},1).qq|--$form->{"$form->{vc}_id"}|;
    $href .= "&$form->{vc}=".$form->escape($form->{$form->{vc}}).qq|--$form->{"$form->{vc}_id"}|;
    $option .= "\n<br>" if ($option);
    $name = ($form->{vc} eq 'customer') ? $locale->text('Customer') : $locale->text('Vendor');
    $option .= "$name : $form->{$form->{vc}}";
  }
  if ($form->{"$form->{vc}number"}) {
    $callback .= "&$form->{vc}number=".$form->escape($form->{"$form->{vc}number"},1);
    $href .= "&$form->{vc}number=".$form->escape($form->{"$form->{vc}number"});
    $option .= "\n<br>" if ($option);
    $name = ($form->{vc} eq 'customer') ? $locale->text('Customer Number') : $locale->text('Vendor Number');
    $option .= qq|$name : $form->{"$form->{vc}number"}|;
  }

  if ($form->{department}) {
    $callback .= "&department=".$form->escape($form->{department},1);
    $href .= "&department=".$form->escape($form->{department});
    ($department) = split /--/, $form->{department};
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Department')." : $department";
  }
  if ($form->{projectnumber}) {
    $callback .= "&projectnumber=".$form->escape($form->{projectnumber},1);
    $href .= "&projectnumber=".$form->escape($form->{projectnumber});
    ($projectnumber) = split /--/, $form->{projectnumber};
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Project')." : $projectnumber";
  }
  if ($form->{employee}) {
    $callback .= "&employee=".$form->escape($form->{employee},1);
    $href .= "&employee=".$form->escape($form->{employee});
    ($employee) = split /--/, $form->{employee};
    $option .= "\n<br>" if ($option);
    if ($form->{ARAP} eq 'AR') {
      $option .= $locale->text('Salesperson');
    } else {
      $option .= $locale->text('Employee');
    }
    $option .= " : $employee";
  }

  if ($form->{invnumber}) {
    $callback .= "&invnumber=".$form->escape($form->{invnumber},1);
    $href .= "&invnumber=".$form->escape($form->{invnumber});
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Invoice Number')." : $form->{invnumber}";
  }
  if ($form->{description}) {
    $callback .= "&description=".$form->escape($form->{description},1);
    $href .= "&description=".$form->escape($form->{description});
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Description')." : $form->{description}";
  }
  if ($form->{ordnumber}) {
    $callback .= "&ordnumber=".$form->escape($form->{ordnumber},1);
    $href .= "&ordnumber=".$form->escape($form->{ordnumber});
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Order Number')." : $form->{ordnumber}";
  }
  if ($form->{ponumber}) {
    $callback .= "&ponumber=".$form->escape($form->{ponumber},1);
    $href .= "&ponumber=".$form->escape($form->{ponumber});
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('PO Number')." : $form->{ponumber}";
  }
  if ($form->{notes}) {
    $callback .= "&notes=".$form->escape($form->{notes},1);
    $href .= "&notes=".$form->escape($form->{notes});
    $option .= "\n<br>" if $option;
    $option .= $locale->text('Notes')." : $form->{notes}";
  }
  if ($form->{warehouse}) {
    $callback .= "&warehouse=".$form->escape($form->{warehouse},1);
    $href .= "&warehouse=".$form->escape($form->{warehouse});
    ($warehouse) = split /--/, $form->{warehouse};
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Warehouse')." : $warehouse";
    delete $form->{l_warehouse};
  }
  if ($form->{shippingpoint}) {
    $callback .= "&shippingpoint=".$form->escape($form->{shippingpoint},1);
    $href .= "&shippingpoint=".$form->escape($form->{shippingpoint});
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Shipping Point')." : $form->{shippingpoint}";
  }
  if ($form->{shipvia}) {
    $callback .= "&shipvia=".$form->escape($form->{shipvia},1);
    $href .= "&shipvia=".$form->escape($form->{shipvia});
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Ship via')." : $form->{shipvia}";
  }
  if ($form->{waybill}) {
    $callback .= "&waybill=".$form->escape($form->{waybill},1);
    $href .= "&waybill=".$form->escape($form->{waybill});
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Waybill')." : $form->{waybill}";
  }
  if ($form->{memo}) {
    $callback .= "&memo=".$form->escape($form->{memo},1);
    $href .= "&memo=".$form->escape($form->{memo});
    $option .= "\n<br>" if $option;
    $option .= $locale->text('Line Item')." : $form->{memo}";
  }
  if ($form->{transdatefrom}) {
    $callback .= "&transdatefrom=$form->{transdatefrom}";
    $href .= "&transdatefrom=$form->{transdatefrom}";
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('From')."&nbsp;".$locale->date(\%myconfig, $form->{transdatefrom}, 1);
  }
  if ($form->{transdateto}) {
    $callback .= "&transdateto=$form->{transdateto}";
    $href .= "&transdateto=$form->{transdateto}";
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('To')."&nbsp;".$locale->date(\%myconfig, $form->{transdateto}, 1);
  }
  if ($form->{open}) {
    $callback .= "&open=$form->{open}";
    $href .= "&open=$form->{open}";
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Open');
  }
  if ($form->{closed}) {
    $callback .= "&closed=$form->{closed}";
    $href .= "&closed=$form->{closed}";
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Closed');
  }
  if ($form->{onhold}) {
    $callback .= "&onhold=$form->{onhold}";
    $href .= "&onhold=$form->{onhold}";
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('On Hold');
  }
  if ($form->{notonhold}) {
    $callback .= "&notonhold=$form->{notonhold}";
    $href .= "&notonhold=$form->{notonhold}";
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Not on Hold');
  }
  if ($form->{paidlate}) {
    $callback .= "&paidlate=$form->{paidlate}";
    $href .= "&paidlate=$form->{paidlate}";
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Paid Late');
  }
  if ($form->{paidearly}) {
    $callback .= "&paidearly=$form->{paidearly}";
    $href .= "&paidearly=$form->{paidearly}";
    $option .= "\n<br>" if ($option);
    $option .= $locale->text('Paid Early');
  }
  if ($form->{detail}) {
    $callback .= "&detail=$form->{detail}";
    $href     .= "&detail=$form->{detail}";
    $option   .= "\n<br>" if ($option);
    if ($form->{detail} eq 'payment') {
      $option .= $locale->text('Payments');
      delete $form->{l_curr};
    } else {
      $option .= $locale->text('Detail');
    }
  }


  @columns = $form->sort_columns($d{columns}->@*);
  unshift @columns, "runningnumber";

  @column_index = ($form->{revtrans}) ? () : qw(delete);

  @curr = split /:/, $form->{currencies};

  if ($form->{l_name}) {
    $form->{l_city} = 'Y';
  }

  if ($form->{l_address}) {
    for (
      'address1', 'streetname', 'buildingnumber', 'address2',
      'state',    'city',       'zipcode',        'country',
      )
    {
      $form->{"l_$_"} = 'Y' if $form->{_flds}{$_};
    }
  }

  if ($form->{l_contact}) {
    for (
      'salutation', 'firstname', 'lastname', 'contacttitle',
      'occupation', 'phone',     'mobile', 'email',
      )
    {
      $form->{"l_$_"} = 'Y' if $form->{_flds}{$_};
    }
  }

  foreach $item (@columns) {
    if ($form->{"l_$item"} eq "Y") {
      push @column_index, $item;

      if ($form->{l_curr} && $item =~ /^(amount|tax|paid|due)$/) {
        for (@curr) {
          push @column_index, "${_}_$item";
        }
      }

      # add column to href and callback
      $callback .= "&l_$item=Y";
      $href .= "&l_$item=Y";
    }
  }

  if ($form->{detail} eq 'detail') {
    @f = grep !/memo/, @column_index;
    @column_index = (@f, (qw(source debit credit accno memo projectnumber)));
  }

  if ($form->{l_subtotal} eq 'Y') {
    $callback .= "&l_subtotal=Y";
    $href .= "&l_subtotal=Y";
  }

  if ($form->{vc} eq 'customer') {
    $employee = $locale->text('Salesperson');
    $name = $locale->text('Customer');
    $namenumber = $locale->text('Customer Number');
    $namefld = "customernumber";
    $vctaxnumber = $locale->text('Taxnumber');
  } else {
    $employee = $locale->text('Employee');
    $name = $locale->text('Vendor');
    $namenumber = $locale->text('Vendor Number');
    $namefld = "vendornumber";
    $vctaxnumber = $locale->text('Taxnumber');
  }

  $form->{allbox} = ($form->{allbox}) ? "checked" : "";
  $action = ($form->{deselect}) ? "deselect_all" : "select_all";

  my %sortable = (
    $namefld       => $namenumber,
    accno          => $locale->text('Account'),
    city           => $locale->text('City'),
    contacttitle   => $locale->text('Title'),
    country        => $locale->text('Country'),
    curr           => $locale->text('Curr'),
    datepaid       => $locale->text('Date Paid'),
    dcn            => $locale->text('DCN'),
    department     => $locale->text('Department'),
    description    => $locale->text('Description'),
    duedate        => $locale->text('Due Date'),
    employee       => $employee,
    email          => $locale->text('E-Mail'),
    firstname      => $locale->text('Firstname'),
    id             => $locale->text('ID'),
    invnumber      => $locale->text('Invoice'),
    lastname       => $locale->text('Lastname'),
    mobile         => $locale->text('Mobile'),
    name           => $name,
    onhold         => "\x{2298}",
    occupation     => $locale->text('Occupation'),
    ordnumber      => $locale->text('Order'),
    paymentaccount => $locale->text('Payment Account'),
    paymentdiff    => $locale->text('+/-'),
    paymentmethod  => $locale->text('Payment Method'),
    phone          => $locale->text('Phone'),
    ponumber       => $locale->text('PO Number'),
    projectnumber  => $locale->text('Project'),
    projectnumber  => $locale->text('Project'),
    salutation     => $locale->text('Salutation'),
    shippingpoint  => $locale->text('Shipping Point'),
    shipvia        => $locale->text('Ship via'),
    source         => $locale->text('Source'),
    taxnumber      => $vctaxnumber,
    till           => $locale->text('Till'),
    transdate      => $locale->text('Date'),
    warehouse      => $locale->text('Warehouse'),
    waybill        => $locale->text('Waybill'),
    zipcode        => $locale->text('Zipcode'),
  );

  my %not_sortable = (
    runningnumber  => '&nbsp;',
    address1       => $locale->text('Address'),
    streetname     => $locale->text('Street'),
    buildingnumber => $locale->text('Number'),
    address2       => $locale->text('Address Line 2'),
    vcnotes        => $locale->text('Notes'),
    netamount      => $locale->text('Amount'),
    tax            => $locale->text('Tax'),
    amount         => $locale->text('Total'),
    paid           => $locale->text('Paid'),
    due            => $locale->text('Due'),
    notes          => $locale->text('Notes'),
    debit          => $locale->text('Debit'),
    credit         => $locale->text('Credit'),
    memo           => $locale->text('Line Item'),
  );

  for (keys %sortable) {
    $column_data{$_} = qq|<th><a class="listheading" href="$href&sort=$_">$sortable{$_}</a></th>|;
  }

  for (keys %not_sortable) {
    $column_data{$_} = qq|<th class="listheading">$not_sortable{$_}</th>|;
  }

  for $item (@curr) {
    for (qw(amount tax netamount paid due)) { $column_data{"${item}_$_"} = "<th>$item</th>" }
  }

  $column_data{delete} = qq|<th class=listheading width=1%><input name="allbox" type=checkbox class=checkbox value="1" $form->{allbox} onChange="CheckAll(); doSubmit(document.main)"><input type=hidden name=action value="$action"></th>|;

  my $onhold_title = qq|title="|.$locale->text('On Hold').qq|"|;
  $column_data{onhold} =~ s/<a/<a $onhold_title/;

  $form->{title} = ($form->{outstanding}) ? $locale->text("$form->{ARAP} Outstanding") : $locale->text("$form->{ARAP} Transactions");

  $form->{title} .= " / $form->{company}";

  if ($form->{action} eq 'spreadsheet') {
    require "$form->{path}/arapss.pl";
    &transactions_spreadsheet($option, \@column_index, \%column_data);
    exit;
  }

  $form->header;

  &check_all(qw(allbox id_));

  print qq|
<body onload="window.focus()">

<form method="post" name="main" action="$form->{script}" />

<table width=100%>
  <tr>
    <th class=listtop>$form->{title} $form->{helpref}</th>
  </tr>
  <tr height="5"></tr>
  <tr>
    <td>$option</td>
  </tr>
  <tr>
    <td>
      <table width=100%>
        <tr class=listheading>
|;

  for (@column_index) { print "\n$column_data{$_}" }

  print qq|
        </tr>
|;


  # add sort and escape callback, this one we use for the add sub
  $form->{callback} = $callback .= "&sort=$form->{sort}";

  # escape callback for href
  $callback = $form->escape($callback);

  if (@{ $form->{transactions} }) {
    $sameitem = $form->{transactions}[0]{_groupitem};
  }

  $i = 0;
  foreach $ref (@{ $form->{transactions} }) {

    $i++;
    $checked{$i} = ($form->{"checked_$i"}) ? "checked" : "";

    if ($form->{l_subtotal} eq 'Y') {
      if ($sameitem ne $ref->{_groupitem}) {
        &subtotal;
        $sameitem = $ref->{_groupitem};
      }
    }

    my $onholdclass = '';
    my $onholdlabel = '';
    if ($ref->{onhold}) {
      $onholdclass = ' class="critical"';
      $onholdlabel = "\x{2298}";
    }

    if ($form->{l_curr}) {
      for $item (@curr) {
        for (qw(tax netamount amount paid due)) { $column_data{"${item}_$_"} = "<td>&nbsp;</td>" }
      }

      if ($form->{defaultcurrency} ne $ref->{curr}) {
        for (qw(netamount amount paid)) { $ref->{"$ref->{curr}_$_"} = $ref->{$_}/$ref->{exchangerate} }

        for (qw(netamount amount paid)) { $column_data{"$ref->{curr}_$_"} = "<td align=right>".$form->format_amount(\%myconfig, $ref->{"$ref->{curr}_$_"}, $form->{precision}, "&nbsp;")."</td>" }

        $column_data{"$ref->{curr}_tax"} = "<td align=right>".$form->format_amount(\%myconfig, $ref->{"$ref->{curr}_amount"} - $ref->{"$ref->{curr}_netamount"}, $form->{precision}, "&nbsp;")."</td>";
        $column_data{"$ref->{curr}_due"} = "<td align=right>".$form->format_amount(\%myconfig, $ref->{"$ref->{curr}_amount"} - $ref->{"$ref->{curr}_paid"}, $form->{precision}, "&nbsp;")."</td>";

        $subtotal{$ref->{curr}}{netamount} += $ref->{"$ref->{curr}_netamount"};
        $subtotal{$ref->{curr}}{amount} += $ref->{"$ref->{curr}_amount"};
        $subtotal{$ref->{curr}}{paid} += $ref->{"$ref->{curr}_paid"};

        $total{$ref->{curr}}{netamount} += $ref->{"$ref->{curr}_netamount"};
        $total{$ref->{curr}}{amount} += $ref->{"$ref->{curr}_amount"};
        $total{$ref->{curr}}{paid} += $ref->{"$ref->{curr}_paid"};
      }

    }

    $column_data{runningnumber} = "<td align=right>$i</td>";

    if ($ref->{paid}) {
      $column_data{delete} = qq|<td>&nbsp;</td>|;
    } else {
      $column_data{delete} = qq|<td><input name="id_$i" class=checkbox type=checkbox value=$ref->{id} $checked{$i}></td>
      <input name="reference_$i" type="hidden" value="$ref->{invnumber}">
|;
    }

    for (qw(netamount amount paid debit credit)) { $column_data{$_} = "<td align=right>".$form->format_amount(\%myconfig, $ref->{$_}, $form->{precision}, "&nbsp;")."</td>" }

    $column_data{tax} = "<td align=right>".$form->format_amount(\%myconfig, $ref->{amount} - $ref->{netamount}, $form->{precision}, "&nbsp;")."</td>";
    $column_data{due} = "<td$onholdclass align=right>".$form->format_amount(\%myconfig, $ref->{amount} - $ref->{paid}, $form->{precision}, "&nbsp;")."</td>";


    $subtotalnetamount += $ref->{netamount};
    $subtotalamount += $ref->{amount};
    $subtotalpaid += $ref->{paid};
    $subtotaldebit += $ref->{debit};
    $subtotalcredit += $ref->{credit};

    $totalnetamount += $ref->{netamount};
    $totalamount += $ref->{amount};
    $totalpaid += $ref->{paid};
    $totaldebit += $ref->{debit};
    $totalcredit += $ref->{credit};

    $module = ($ref->{invoice}) ? ($form->{ARAP} eq 'AR') ? "is.pl" : "ir.pl" : $form->{script};
    $module = ($ref->{till}) ? "ps.pl" : $module;

    my $accesskey
      = $i == @{$form->{transactions}} ? qq| accesskey="0" title="[0]"|
      : $i < 10                        ? qq| accesskey="$i" title="[$i]"|
      :                                  '';

    my $invclass       = qq|invnumber-l $module-l| =~ s/\.pl//r;
    $column_data{invnumber} = qq|<td$onholdclass><a class="$invclass" href="$module?action=edit&id=$ref->{id}&path=$form->{path}&login=$form->{login}&callback=$callback"$accesskey>$ref->{invnumber}&nbsp;</a></td>|;

    for (qw(notes description memo vcnotes)) { $ref->{$_} =~ s/\r?\n/<br>/g }
    for (qw(transdate datepaid duedate)) { $column_data{$_} = "<td nowrap>$ref->{$_}&nbsp;</td>" }
    for (
      'address1',     'streetname', 'buildingnumber', 'address2',       'city',
      'contacttitle', 'country',    'dcn',            'department',     'description',
      'employee',     'firstname',  'lastname',       'memo',           'mobile',
      'notes',        'occupation', 'ordnumber',      'paymentaccount', 'paymentmethod',
      'phone',        'ponumber',   'projectnumber',  'salutation',     'shippingpoint',
      'shipvia',      'source',     'state',          'taxnumber',      'till',
      'vcnotes',      'warehouse',  'waybill',        'zipcode',        $namefld,
      )
    {
      $column_data{$_} = "<td>$ref->{$_}&nbsp;</td>";
    }

    if ($ref->{waybill} =~ qr|^https?://([^/]+)/|) {
      $column_data{waybill} = qq|<td><a href="$ref->{waybill}" target="_blank">$1</a></td>|;
    }

    $column_data{email} = qq|<td><a class="email-l" href="mailto:$ref->{email}">$ref->{email}</a></td>|;

    if ($ref->{paymentdiff} <= 0) {
      $column_data{paymentdiff} = qq|<td class="plus1" align=right>$ref->{paymentdiff}&nbsp;</td>|;
    } else {
      $column_data{paymentdiff} = qq|<td class="plus0" align=right>+$ref->{paymentdiff}&nbsp;</td>|;
    }

    if ($ref->{onhold}) {
      $column_data{onhold} = "<td$onholdclass align=center>$onholdlabel</td>";
    } else {
      $column_data{onhold} = "<td>&nbsp;</td>";
    }

    for (qw(id curr accno)) { $column_data{$_} = "<td>$ref->{$_}</td>" }

    $column_data{name} = qq|<td><a class="name-l" href=ct.pl?path=$form->{path}&login=$form->{login}&action=edit&id=$ref->{"$form->{vc}_id"}&db=$form->{vc}&callback=$callback>$ref->{name}</a></td>|;

    if ($ref->{id} != $sameid) {
      $j++; $j %= 2;
    }

    print "
        <tr class=listrow$j>
";

    for (@column_index) { print "\n$column_data{$_}" }

    print qq|
        </tr>
|;
    $sameid = $ref->{id};
  }

  if ($form->{l_subtotal} eq 'Y') {
    &subtotal;
  }

  $form->{rowcount} = $i;

  # print totals
  print qq|
        <tr class=listtotal>
|;

  for (@column_index) { $column_data{$_} = "<td>&nbsp;</td>" }

  $column_data{netamount} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $totalnetamount, $form->{precision}, "&nbsp;")."</th>";
  $column_data{tax} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $totalamount - $totalnetamount, $form->{precision}, "&nbsp;")."</th>";
  $column_data{amount} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $totalamount, $form->{precision}, "&nbsp;")."</th>";
  $column_data{paid} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $totalpaid, $form->{precision}, "&nbsp;")."</th>";
  $column_data{due} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $totalamount - $totalpaid, $form->{precision}, "&nbsp;")."</th>";
  $column_data{debit} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $totaldebit, $form->{precision}, "&nbsp;")."</th>";
  $column_data{credit} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $totalcredit, $form->{precision}, "&nbsp;")."</th>";

  if ($form->{l_curr}) {
    for $item (@curr) {
      $column_data{"${item}_netamount"} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $total{$item}{netamount}, $form->{precision}, "&nbsp;")."</th>";
      $column_data{"${item}_tax"} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $total{$item}{amount} - $total{$item}{netamount}, $form->{precision}, "&nbsp;")."</th>";
      $column_data{"${item}_amount"} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $total{$item}{amount}, $form->{precision}, "&nbsp;")."</th>";
      $column_data{"${item}_paid"} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $total{$item}{paid}, $form->{precision}, "&nbsp;")."</th>";
      $column_data{"${item}_due"} = "<th class=listtotal align=right>".$form->format_amount(\%myconfig, $total{$item}{amount} - $total{$item}{paid}, $form->{precision}, "&nbsp;")."</th>";
    }
  }

  for (@column_index) { print "\n$column_data{$_}" }

  if ($myconfig{acs} !~ /$form->{ARAP}--$form->{ARAP}/) {
    $i = 1;

    unless ($form->{revtrans}) {
      $button{'Select all'}{code} = qq|<button class="submit" type="submit" name="action" value="select_all" accesskey="A" title="[A]">|.$locale->text('Select all').qq|</button> |;
      $button{'Select all'}{order} = $i++;

      $button{'Deselect all'}{code} = qq|<button class="submit" type="submit" name="action" value="deselect_all" accesskey="A" title="[A]">|.$locale->text('Deselect all').qq|</button> |;
      $button{'Deselect all'}{order} = $i++;
    }

    if ($form->{ARAP} eq 'AR') {
      unless ($form->{till}) {
        $button{'AR--Add Transaction'}{code} = qq|<button class="submit" type="submit" name="action" value="ar_transaction">|.$locale->text('AR Transaction').qq|</button> |;
        $button{'AR--Add Transaction'}{order} = $i++;
        $button{'AR--Sales Invoice'}{code} = qq|<button class="submit" type="submit" name="action" value="sales_invoice_">|.$locale->text('Sales Invoice.').qq|</button> |;
        $button{'AR--Sales Invoice'}{order} = $i++;
      }

      unless ($form->{revtrans}) {
        $button{'AR--Delete Transactions'}{code} = qq|<button class="negative submit" type="submit" name="action" value="delete_transactions" accesskey="D" title="[D]">|.$locale->text('Delete Transactions').qq|</button> |;
        $button{'AR--Delete Transactions'}{order} = $i++;
      }

      if ($myconfig{acs} =~ /AR--Add Transaction/) {
        $myconfig{acs} .= ";AR--Delete Transactions";
      }

    } else {
      $button{'AP--Add Transaction'}{code} = qq|<button class="submit" type="submit" name="action" value="ap_transaction">|.$locale->text('AP Transaction').qq|</button> |;
      $button{'AP--Add Transaction'}{order} = $i++;
      $button{'AP--Vendor Invoice'}{code} = qq|<button class="submit" type="submit" name="action" value="vendor_invoice_">|.$locale->text('Vendor Invoice.').qq|</button> |;
      $button{'AP--Vendor Invoice'}{order} = $i++;

      unless ($form->{revtrans}) {
        $button{'AP--Delete Transactions'}{code} = qq|<button class="negative submit" type="submit" name="action" value="delete_transactions">|.$locale->text('Delete Transactions').qq|</button> |;
        $button{'AP--Delete Transactions'}{order} = $i++;
      }

      if ($myconfig{acs} =~ /AP--Add Transaction/) {
        $myconfig{acs} .= ";AP--Delete Transactions";
      }

    }

    $button{spreadsheet}{code} = qq|<button class="submit" type="submit" name="action" value="spreadsheet" accesskey="X" title="[X]">|.$locale->text('Spreadsheet').qq|</button>|;
    $button{spreadsheet}{order} = $i++;

    unless ($form->{revtrans}) {
      if ($form->{deselect}) {
        delete $button{'Select all'};
      } else {
        delete $button{'Deselect all'};
      }
    }

    foreach $item (split /;/, $myconfig{acs}) {
      delete $button{$item};
    }
  }

  print qq|
        </tr>
      </table>
    </td>
  </tr>
  <tr>
    <td><hr class="thick"></td>
  </tr>
</table>

<br>
|;

  $form->{helpref} = $form->escape($form->{helpref},1);

  $form->hide_form("$form->{vc}", "$form->{vc}_id");
  $form->hide_form(qw(rowcount helpref callback path login));

  foreach $item (sort { $a->{order} <=> $b->{order} } %button) {
    print $item->{code};
  }

  if ($form->{menubar}) {
    require "$form->{path}/menu.pl";
    &menubar;
  }

  print qq|
</form>

</body>
</html>
|;

}


sub subtotal {

  for (@column_index) { $column_data{$_} = "<th>&nbsp;</th>" }

  $column_data{tax} = "<th class=listsubtotal align=right>".$form->format_amount(\%myconfig, $subtotalamount - $subtotalnetamount, $form->{precision}, "&nbsp;")."</th>";
  $column_data{amount} = "<th class=listsubtotal align=right>".$form->format_amount(\%myconfig, $subtotalamount, $form->{precision}, "&nbsp;")."</th>";
  $column_data{paid} = "<th class=listsubtotal align=right>".$form->format_amount(\%myconfig, $subtotalpaid, $form->{precision}, "&nbsp;")."</th>";
  $column_data{due} = "<th class=listsubtotal align=right>".$form->format_amount(\%myconfig, $subtotalamount - $subtotalpaid, $form->{precision}, "&nbsp;")."</th>";
  $column_data{debit} = "<th class=listsubtotal align=right>".$form->format_amount(\%myconfig, $subtotaldebit, $form->{precision}, "&nbsp;")."</th>";
  $column_data{credit} = "<th class=listsubtotal align=right>".$form->format_amount(\%myconfig, $subtotalcredit, $form->{precision}, "&nbsp;")."</th>";


  if ($form->{l_curr}) {
    for $item (@curr) {
      $column_data{"${item}_tax"} = "<th class=listsubtotal align=right>".$form->format_amount(\%myconfig, $subtotal{$item}{amount} - $subtotal{$item}{netamount}, $form->{precision}, "&nbsp;")."</th>";
      $column_data{"${item}_amount"} = "<th class=listsubtotal align=right>".$form->format_amount(\%myconfig, $subtotal{$item}{amount}, $form->{precision}, "&nbsp;")."</th>";
      $column_data{"${item}_paid"} = "<th class=listsubtotal align=right>".$form->format_amount(\%myconfig, $subtotal{$item}{paid}, $form->{precision}, "&nbsp;")."</th>";
      $column_data{"${item}_due"} = "<th class=listsubtotal align=right>".$form->format_amount(\%myconfig, $subtotal{$item}{mount} - $subtotal{$item}{paid}, $form->{precision}, "&nbsp;")."</th>";
    }
  }

  $subtotalnetamount = 0;
  $subtotalamount = 0;
  $subtotalpaid = 0;
  $subtotaldebit = 0;
  $subtotalcredit = 0;

  print "<tr class=listsubtotal>";

  for (@column_index) { print "\n$column_data{$_}" }

print "
</tr>
";

  for $item (@curr) {
    for (map { "${item}_$_" } qw(tax amount paid due)) { $column_data{$_} = "<th>&nbsp;</th>" }
    $subtotal{$item}{netamount} = 0;
    $subtotal{$item}{amount} = 0;
    $subtotal{$item}{paid} = 0;
  }

}


sub select_all {

  $form->{callback} .= "&allbox=1&deselect=1";
  for $i (1 .. $form->{rowcount}) { $form->{callback} .= "&checked_$i=1" }
  $form->redirect;

}


sub deselect_all { $form->redirect }


sub delete_transactions {

  for (1 .. $form->{rowcount}) {
    if ($form->{"id_$_"}) {
      $ok = 1;
      last;
    }
  }

  $form->error($locale->text('Nothing selected!')) unless $ok;

  $form->{title} = $locale->text('Confirm!');

  $form->header;

  print qq|
<body>

<form method="post" name="main" action=$form->{script}>

<h2 class=confirm>$form->{title}</h2>

<h4>|.$locale->text('Are you sure you want to delete the following Transactions?').qq|</h4>|;

  for (1 .. $form->{rowcount}) {
    if ($form->{"id_$_"}) {
      print qq|$form->{"reference_$_"}<br>|;
    }
  }

  $form->{action} = "yes__delete_transactions";

  $form->hide_form;

  print qq|
<p>
<button name="action" class="critical submit" type="submit" value="yes__delete_transactions" accesskey="J" title="|.$locale->text('Yes, delete transactions').qq| [J]">|.$locale->text('Yes, delete transactions').qq|</button>
<button name="action" class="submit" type="submit" value="cancel_continue" accesskey="K" title="|.$locale->text('Cancel').qq| [K]">|.$locale->text('Cancel').qq|</button>

</form>

</body>
</html>
|;

}


sub yes__delete_transactions {

  $SIG{INT} = 'IGNORE';

  $form->redirect if SL::AA->delete_transactions(\%myconfig, $form, $slconfig{spool});

  $form->error($locale->text('Unable to delete:')." $form->{notdeleted}");

}


# defaults for reports

sub _search_defaults {
  my %defaults = (
    checkboxes => {
      open             => 'checked',
      closed           => 'checked',
      onhold           => '',
      notonhold        => '',
      paidlate         => '',
      paidearly        => '',
      l_runningnumber  => '',
      l_id             => '',
      l_invnumber      => 'checked',
      l_ordnumber      => '',
      l_description    => 'checked',
      l_ponumber       => '',
      l_transdate      => 'checked',
      l_name           => 'checked',
      l_customernumber => '',
      l_vendornumber   => '',
      l_taxnumber      => '',
      l_address        => '',
      l_contact        => '',
      l_vcnotes        => '',
      l_employee       => '',
      l_department     => '',
      l_projectnumber  => '',
      l_netamount      => '',
      l_tax            => '',
      l_amount         => 'checked',
      l_curr           => '',
      l_datepaid       => '',
      l_onhold         => 'checked',
      l_paymentdiff    => '',
      l_paid           => 'checked',
      l_paymentaccount => '',
      l_paymentmethod  => '',
      l_duedate        => '',
      l_due            => '',
      l_dcn            => '',
      l_memo           => '',
      l_notes          => '',
      l_till           => '',
      l_warehouse      => '',
      l_shippingpoint  => '',
      l_shipvia        => '',
      l_waybill        => '',
      l_subtotal       => '',
    },
    radiobuttons => {
      interval => {
        current => 'checked',
        month   => '',
        quarter => '',
        year    => '',
      },
      detail => {
        summary => 'checked',
        detail  => '',
        payment => '',
      },
    },
    focus => $form->{outstanding} ? $form->{vc} : 'invnumber',
  );

  return \%defaults;
}


sub _transactions_defaults {
  my %defaults = (
    columns => [
      'transdate',      'id',             'invnumber',    'onhold',
      'ordnumber',      'ponumber',       'description',  'name',
      'customernumber', 'vendornumber',   'taxnumber',    'address1',
      'streetname',     'buildingnumber', 'address2',     'state',
      'city',           'zipcode',        'country',      'salutation',
      'firstname',      'lastname',       'contacttitle', 'occupation',
      'phone',          'mobile',         'email',        'vcnotes',
      'netamount',      'tax',            'amount',       'paid',
      'paymentaccount', 'paymentmethod',  'due',          'curr',
      'datepaid',       'duedate',        'dcn',          'memo',
      'notes',          'till',           'employee',     'warehouse',
      'shippingpoint',  'shipvia',        'waybill',      'paymentdiff',
      'department',     'projectnumber',
    ],
    sort      => 'transdate',
    direction => '',
  );

  return \%defaults;
}


=encoding utf8

=head1 NAME

bin/mozilla/aa.pl - AR / AP

=head1 DESCRIPTION

L<bin::mozilla::aa> contains functions for ar / ap.

=head1 DEPENDENCIES

L<bin::mozilla::aa>

=over

=item * uses
L<SL::VR>

=item * requires
L<bin::mozilla::menu>

=item * optionally requires
F<< bin/mozilla/custom/$form->{login}/aa.pl >>,
F<bin/mozilla/custom/aa.pl>

=back

=head1 FUNCTIONS

L<bin::mozilla::aa> implements the following functions:

=head2 add

=head2 create_links

=head2 delete

=head2 delete_transactions

=head2 deselect_all

=head2 display_form

=head2 edit

=head2 form_footer

=head2 form_header

=head2 post

=head2 search

=head2 select_all

=head2 subtotal

=head2 transactions

=head2 update

=head2 yes

=head2 yes__delete_transactions

=head1 INTERNAL FUNCTIONS

=head2 _search_defaults

=head2 _transactions_defaults

=cut
