class OrdersController < ApplicationController
  before_action :set_job, only: [ :new, :create ]
  before_action :set_order, only: [ :show, :edit, :update, :advance, :destroy ]

  # The index's status views, by the `show` param. Named after what the money is doing, the same
  # split as the dashboard's cards, rather than one tab per status.
  VIEWS = {
    "to_bill" => :to_bill,
    "awaiting_payment" => :awaiting_payment,
    "overdue" => :overdue,
    "paid" => :paid_status,
    "cancelled" => :cancelled_status
  }.freeze

  # GET /orders
  # GET /jobs/:job_id/orders
  def index
    @job = Job.find(params[:job_id]) if params[:job_id]
    orders = policy_scope(@job ? @job.orders : Order)
    @view = params[:show] if VIEWS.key?(params[:show])

    @q = orders.ransack(params[:q])
    found = @q.result
    @counts = VIEWS.transform_values { |scope| found.public_send(scope).count }.merge(nil => found.count)

    found = found.public_send(VIEWS[@view]) if @view
    @total = found.sum(:total)
    # Money still owed reads most overdue first, like the dashboard; everything else newest first.
    found = found.order(Order.arel_table[:due_date].asc.nulls_last) if @view.in?(%w[awaiting_payment overdue])
    @pagy, @orders = pagy(found.includes(:customer, :job).order(created_at: :desc, id: :desc))
  end

  # GET /orders/:id
  def show
    authorize @order
  end

  # GET /jobs/:job_id/orders/new
  def new
    @order = @job.orders.build(customer: @job.customer)
    authorize @order
  end

  # GET /orders/:id/edit
  def edit
    authorize @order
  end

  # POST /jobs/:job_id/orders/
  def create
    @order = @job.orders.build(order_params)
    authorize @order

    respond_to do |format|
      if @order.save
        format.html { redirect_to @order, notice: "Order was successfully created." }
        format.json { render :show, status: :created, location: @order }
      else
        format.html { render :new, status: :unprocessable_content }
        format.json { render json: @order.errors, status: :unprocessable_content }
      end
    end
  end

  # PATCH/PUT /orders/:id
  def update
    authorize @order
    respond_to do |format|
      if @order.update(order_params)
        format.html { redirect_to @order, notice: "Order was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @order }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.json { render json: @order.errors, status: :unprocessable_content }
      end
    end
  end

  # PATCH /orders/:id/advance?to=confirmed|invoiced|paid
  def advance
    authorize @order, :update?

    if @order.advance_to(params[:to])
      redirect_to @order, notice: "Order marked as #{@order.status}.", status: :see_other
    else
      redirect_to @order, alert: "This order is already #{@order.status}.", status: :see_other
    end
  end

  # DELETE /orders/:id
  def destroy
    @job = @order.job
    authorize @order

    if @order.destroy
      respond_to do |format|
        format.html { redirect_to job_orders_path(@job), notice: "Order was successfully destroyed.", status: :see_other }
        format.json { head :no_content }
      end
    else
      redirect_to job_orders_path(@job), alert: "Could not delete order.", status: :see_other
    end
  end

  private

  def set_job
    @job = Job.find(params[:job_id])
  end

  def set_order
    @order = Order.find(params[:id])
  end

  def order_params
    params.expect(order: [
      :status, :tax_rate, :issued_date, :due_date, :notes,
      line_items_attributes: [ [ :id, :item_type, :quantity, :unit, :unit_price, :description, :_destroy ] ]
    ])
  end
end
